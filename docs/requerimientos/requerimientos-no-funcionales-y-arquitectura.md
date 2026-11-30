# Requerimientos No Funcionales (RNF), Arquitectura y API

## 1. Requerimientos No Funcionales (RNF)

### RNF01 — Arquitectura Hexagonal en Backend (*Ports & Adapters*)
- El backend se organiza en capas; las dependencias solo apuntan hacia el dominio:

  ```
  src/
  ├── domain/                 Reglas puras (sin Express, Prisma ni red)
  ├── application/
  │   ├── ports/              Interfaces (puertos) que la aplicación necesita
  │   └── use-cases/          Un caso de uso por archivo: auth/, reports/, rescuer/, admin/
  ├── infrastructure/
  │   ├── adapters/           Implementaciones de los puertos (Prisma, CLIP, Nominatim, Google…)
  │   ├── http/               Adaptador de entrada Express: rutas, middlewares, errores
  │   ├── config.ts           Variables de entorno
  │   └── container.ts        Raíz de composición: conecta adaptadores y casos de uso
  ├── tests/                  Pruebas de la API con adaptadores en memoria
  └── server.ts               Arranque
  ```

- Las rutas HTTP no contienen reglas de negocio: validan el transporte y llaman a un caso de uso. Los casos de uso lanzan errores de dominio (`ValidationError`, `ForbiddenError`, `ConflictError`…) que `http/errorHandler.ts` traduce a `400/401/403/404/409/503`.
- **Puertos y adaptadores activos (`application/ports` → `infrastructure/adapters`):**
  - `AnimalDetectionPort` → `SmartVisionAdapter` (IA local CLIP `@huggingface/transformers` y modo `mock`).
  - `GeocodingPort` → `NominatimGeocodingAdapter` (OpenStreetMap Nominatim + caché en memoria + *fallback* geográfico del DMQ).
  - `DuplicateDetectionPort` → `PrismaDuplicateDetectionAdapter`: preselección en **PostGIS** con `ST_DWithin` sobre la columna `location` (`geography`, índice GIST) más la ventana de tiempo; luego el dominio (`duplicates.ts`) aplica la distancia de Haversine, la similitud del coseno y el puntaje. Parámetros `DUPLICATE_RADIUS_METERS` = 300, `DUPLICATE_WINDOW_HOURS` = 48, `DUPLICATE_MIN_TEXT_SIMILARITY` = 0.1.
  - `UserRepositoryPort`, `ReportRepositoryPort` → `PrismaUserRepository`, `PrismaReportRepository` (Supabase Postgres).
  - `AccessTokenVerifierPort` → `SupabaseJwtVerifier`: valida los JWT de Supabase Auth (ES256) con las claves públicas del proyecto (JWKS, `jose`).
  - `PhotoStoragePort` → `SupabasePhotoStorage` (bucket `reportes` de Supabase Storage); `LocalPhotoStorage` solo en desarrollo sin `SUPABASE_SECRET_KEY`.
  - `PhotoUploadRepositoryPort` → `PrismaPhotoUploadRepository` (tabla `photo_uploads`: resultado de la IA, límites por persona, reserva atómica de la foto y limpieza de huérfanas).
  - La identidad (registro, login, verificación de correo, Google/Facebook, recuperación de contraseña y sesiones anónimas) la gestiona **Supabase Auth** directamente desde la app.
- **Dominio puro (`src/domain/`):** `user.ts` (roles, verificación y datos de contacto), `report.ts` (entidad, gravedad, condiciones, regla de descarte), `reportLifecycle.ts` (prioridad, línea de estados y transiciones permitidas), `photo.ts` (tipo de imagen por firma del archivo), `similarity.ts` (Haversine y coseno), `duplicates.ts` (filtro y puntaje de posibles duplicados), `trackingCode.ts` (código RF07 sin caracteres ambiguos) y `errors.ts`.
- **Pruebas (`pnpm test`):** `domain/domain.test.ts` (reglas puras), `tests/api.test.ts` (API completa con adaptadores en memoria, organizada por HU y criterio de aceptación) e `infrastructure/adapters/PrismaDuplicateDetectionAdapter.db.test.ts` (consulta PostGIS real dentro de una transacción que se revierte; se omite si la base no está disponible).

### RNF02 — Seguridad, Autenticación y Autorización
- **Identidad con Supabase Auth:** contraseñas con `bcrypt` (costo 10), mínimo 8 caracteres (validado en la app y configurable en Supabase), **verificación del correo** antes del primer inicio de sesión y recuperación de contraseña con enlace de un solo uso (correos por SMTP de Brevo).
- **Tokens de Sesión:** JWT firmados por Supabase con **ES256**. El backend los valida con las claves públicas del proyecto (JWKS: firma, emisor, audiencia `authenticated` y expiración), sin compartir secretos. Los middlewares leen el rol y el estado **actuales** del perfil en `public.users`: si el administrador retira una verificación, el acceso se corta de inmediato aunque el JWT siga vigente.
- **Sesiones anónimas:** quien reporta sin cuenta recibe una sesión anónima de Supabase; no puede elegir rol ni entrar a paneles (`requireRegistered`, `requireVerifiedRescuer`, `requireAdmin` → `403`).
- **Base de datos cerrada a la Data API:** RLS activo en `users`, `reports`, `report_notes` y `photo_uploads`, sin políticas de escritura; solo el backend (rol `postgres`) escribe. Cada usuario puede leer únicamente su perfil.
- **Validación real de archivos:** el tipo de la foto se decide por su firma (*magic bytes* JPEG/PNG), no por el `Content-Type` declarado.
- **Errores sin filtración:** los errores inesperados se registran en el servidor y el cliente solo recibe «Error interno del servidor».
- **Administración:** la cuenta `ADMIN` solo se crea con `pnpm seed` (a partir de `ADMIN_EMAIL` / `ADMIN_PASSWORD`) o con SQL desde el panel de Supabase; el trigger de registro y `POST /api/v1/auth/profile` rechazan ese rol. Los endpoints `/api/v1/admin/*` exigen `authenticateJWT` + `requireAdmin`.
- **Auditoría de Endpoints de Rescate:** Ningún endpoint de gestión o moderación de rescate puede quedar expuesto sin la cadena de middlewares `authenticateJWT` y `requireVerifiedRescuer`.
- **Protección contra Manipulación de IA:** El resultado de la IA (`hasAnimal`, `confidence`, `label`) se guarda en la tabla `photo_uploads` al subir la foto (válido 2 horas), impidiendo que un cliente modifique el veredicto al enviar el formulario final. Solo quien subió la foto puede usarla (`403` en otro caso).
- **Peticiones repetidas:** cada foto genera como máximo un reporte (índice único y reserva atómica); un envío repetido recibe el mismo reporte (`200`, `alreadySubmitted: true`). Máximo 10 fotos sin reportar por persona y hora (`429`); las fotos no usadas se borran de Storage. La app descarta respuestas de fotos reemplazadas y bloquea los dobles toques. Detalle en [SUPABASE-CONFIGURACION.md §4](../SUPABASE-CONFIGURACION.md).
- **Limitación de Tasa (*Rate Limiting*):**
  - Subida y análisis de imágenes con IA (`/api/v1/reports/upload-photo`): máximo **10 peticiones por minuto** por IP (`uploadRateLimiter`).
  - Creación de reportes (`/api/v1/reports`): máximo **20 peticiones por minuto** por IP (`reportRateLimiter`).
  - Consulta por código (`/api/v1/reports/track/:code`) y verificación de duplicados: **30 por minuto** por IP.
  - Completar perfil y vincular reportes anónimos: **30 cada 15 minutos** por IP. El registro, el login y los correos los limita Supabase Auth (*Authentication → Rate Limits*).

### RNF03 — Aplicación Web Progresiva (PWA) y Diseño Responsivo
- Interfaz *mobile-first* optimizada para uso en exteriores en Quito, con áreas táctiles mínimas de `44px–46px` y soporte de instalación PWA (`PwaInstaller` en Flutter + captura de `beforeinstallprompt` en `web/index.html`), además de compilación nativa para Android e iOS.
- Visor cartográfico adaptativo: modal a pantalla completa en pantallas móviles y ventana modal centrada en escritorio.

### RNF04 — Rendimiento y Disponibilidad
- **Precarga del Modelo IA (`warmUp`):** Al iniciar el servidor backend, `SmartVisionAdapter.warmUp()` carga en segundo plano el pipeline `Xenova/clip-vit-base-patch32` en memoria para reducir la latencia del primer reporte.
- **Tolerancia a Fallos en Geocodificación:** Timeout máximo de `4 segundos` hacia Nominatim, caché de `1 hora` por cuadrícula de coordenadas y resolución local de respaldo para las zonas de Quito.

### RNF05 — Clean Architecture en el Cliente Flutter (`apps/flutter_app`)
- **Regla de dependencias:** `presentation → domain ← data`. El dominio es Dart puro (sin Flutter ni paquetes externos) y no conoce las capas externas; `test/architecture_test.dart` lo verifica automáticamente.
- **`domain/`:** entidades, contratos de repositorio (`abstract interface class`), servicios de dominio puros (`PhotoValidator`, `QuitoSectorEstimator`) y **un caso de uso por archivo** (`LoginUser`, `RegisterUser`, `AnalyzeReportPhoto`, `DetectCurrentLocation`, `ResolveSector`, `FindPossibleDuplicates`, `SubmitReport`, `GetCaseStatus`, `GetMyReports`, `GetRescuerReports`, `DiscardReport`, `UpdateCaseStatus`, etc.).
- **`data/`:** *datasources* remotos (`ApiClient` → API REST v1), del dispositivo (`geolocator`) y locales (`shared_preferences`); modelos JSON; implementaciones de repositorio que traducen excepciones (`ServerException`, `NetworkException`, `DeviceLocationException`) a fallos de dominio (`Failure`).
- **`presentation/`:** controladores `ChangeNotifier` que solo invocan casos de uso, páginas y widgets.
- **Errores tipados:** cada caso de uso devuelve `Result<T>` (`Ok` / `Err`) con fallos `ValidationFailure`, `UnauthorizedFailure` (401), `ForbiddenFailure` (403, rescatista pendiente), `NotFoundFailure` (404, código inexistente), `NetworkFailure`, `LocationFailure`.
- **Inyección de dependencias:** `core/di/injection_container.dart` (`get_it`) es la raíz de composición; los widgets reciben controladores y casos de uso mediante `provider`.

---

## 2. Modelo de Datos Actual (Supabase Postgres / Prisma)

Creado por las migraciones de `supabase/migrations/` y reflejado en `apps/backend/prisma/schema.prisma`:

### Tabla `users` (`User`) — perfil 1:1 con `auth.users`
| Campo | Tipo | Descripción |
| :--- | :--- | :--- |
| `id` | `UUID` | Mismo id que `auth.users.id` (se borra en cascada con la cuenta de Supabase). |
| `email` | `String?` | Correo (único); `null` en sesiones anónimas. |
| `name` | `String` | Nombre completo o nombre de la fundación. |
| `role` | `Role` | `CIUDADANO`, `RESCATISTA`, `FUNDACION`, `ADMIN`. |
| `status` | `AccountStatus` | `ACTIVO` o `PENDIENTE_VERIFICACION`. |
| `phone` | `String?` | Teléfono de contacto (obligatorio para rescatistas/fundaciones). |
| `coverageZone` | `String?` | Zona o sector de cobertura en Quito. |
| `authProvider` | `String` | `email`, `google`, `facebook` o `anonymous`. |
| `isAnonymous` | `Boolean` | Sesión anónima de Supabase (reporte sin cuenta). |
| `emailConfirmedAt` | `DateTime?` | Fecha de verificación del correo (sincronizada por trigger). |
| `profileCompleted` | `Boolean` | `false` hasta elegir rol en el primer ingreso social. |
| `createdAt` / `updatedAt` | `DateTime` | Fechas de registro y última modificación. |

> La contraseña no está en esta tabla: la guarda Supabase Auth (`auth.users`, bcrypt).

### Tabla `reports` (`Report`)
| Campo | Tipo | Descripción |
| :--- | :--- | :--- |
| `id` | `String (UUID)` | Identificador único del reporte / número de ticket. |
| `photoUrl` | `String` (único) | URL pública de la foto en Supabase Storage (bucket `reportes`). Una foto, un reporte. |
| `isAnimalDetected` | `Boolean` | Resultado booleano del análisis de visión artificial. |
| `confidenceScore` | `Float` | Nivel de confianza arrojado por el modelo CLIP (`0.0` a `1.0`). |
| `detectedLabel` | `String?` | Etiqueta clasificada (`dog`, `cat`, `other_animal`, `persona_detectada`, etc.). |
| `verificationStatus` | `VerificationStatus` | `VERIFICADO`, `POR_VERIFICAR`, `DESCARTADO`. |
| `discardReason` | `String?` | Motivo de descarte registrado por el rescatista (ej. `'no es un animal'`). |
| `description` | `String?` | Descripción o referencia ingresada por el reportante. |
| `trackingCode` | `String` | Código público único de 10 caracteres (`@unique`) para el seguimiento sin cuenta (RF07). |
| `status` | `String` | Ciclo de vida: `REPORTADO` → `EN_RUTA` → `RESCATADO` → `CERRADO` (además `CANCELADO`, `DESCARTADO`; `RESUELTO` heredado se muestra como `Rescatado`). |
| `severity` | `Severity?` | Gravedad observada: `ESTABLE`, `NECESITA_AYUDA`, `URGENTE` (obligatoria al crear, RF05). |
| `conditions` | `String[]` | Condiciones opcionales: `HERIDO`, `ATROPELLADO`, `SIN_COMIDA`, `ATRAPADO` (RF05). |
| `parentReportId` | `String?` | Caso principal al que se asoció el reporte con «Sí, es el mismo» (RF06). |
| `linkedReportsCount` | `Int` | Número de reportes asociados al caso principal (RF06). |
| `latitude` | `Float?` | Latitud geográfica del incidente (WGS84). |
| `longitude` | `Float?` | Longitud geográfica del incidente (WGS84). |
| `sector` | `String?` | Barrio, parroquia o sector aproximado en Quito. |
| `location` | `geography(Point, 4326)?` | Punto PostGIS **calculado por la base** a partir de `latitude`/`longitude` (columna `GENERATED ... STORED`, solo lectura) con índice GIST `reports_location_gist_idx`. Lo usa la búsqueda de duplicados (`ST_DWithin`). |
| `userId` | `String?` | FK opcional al usuario que creó el reporte. |
| `createdAt` | `DateTime` | Fecha y hora de creación del reporte. |
| `updatedAt` | `DateTime` | Última actualización del caso. |

### Tabla `report_notes` (`ReportNote`) — RF08
| Campo | Tipo | Descripción |
| :--- | :--- | :--- |
| `id` | `String (UUID)` | Identificador de la nota. |
| `reportId` | `String` | Reporte al que pertenece. |
| `authorId` | `String?` | Rescatista que registró el cambio. |
| `status` | `String` | Estado asignado en ese momento. |
| `note` | `String?` | Nota pública visible en la consulta por código. |
| `createdAt` | `DateTime` | Fecha del cambio (usada en la línea de tiempo). |

---

### Tabla `photo_uploads` (`PhotoUpload`) — RF02/RF03
| Campo | Tipo | Descripción |
| :--- | :--- | :--- |
| `photoUrl` | `String` (único) | URL pública de la foto subida. |
| `storagePath` | `String` | Ruta en el bucket (para borrarla si nunca se usa). |
| `uploaderKey` | `String` | `user:<uuid>` (sesión normal o anónima) o `ip:<sha256>` (sin sesión). |
| `uploaderId` | `UUID?` | Perfil que subió la foto. |
| `isAnimalDetected`, `confidence`, `detectedLabel` | — | Resultado de la IA, decidido en el servidor. |
| `expiresAt` | `DateTime` | Plazo para usarla en un reporte (2 h por defecto). |
| `consumedAt` | `DateTime?` | Reserva atómica al crear el reporte (evita dobles envíos). |
| `reportId` | `String?` | Reporte creado con la foto. |

### Triggers de la base
- `on_auth_user_created_huellas` / `on_auth_user_updated_huellas` (en `auth.users`): crean y sincronizan el perfil.
- `refresh_linked_reports_count` (en `reports`): mantiene `linked_reports_count` del caso principal (RF06).
- `set_updated_at` (en `users` y `reports`).

## 3. Catálogo de Endpoints REST (`v1`)

| Método | Ruta | Autenticación | Descripción | Requerimiento |
| :---: | :--- | :--- | :--- | :---: |
| `POST` | `/api/v1/auth/profile` | `authenticateJWT` + `requireRegistered` | Primer ingreso con Google/Facebook: `{ role, phone?, coverageZone? }`. Rescatista/fundación quedan pendientes; el rol no cambia si el perfil ya estaba completo. | RF01 |
| `POST` | `/api/v1/reports/upload-photo` | Opcional (`optionalAuth`, Rate Limited) | Subida de foto (`JPG`/`PNG`) a Supabase Storage y detección de animal con IA CLIP. `429` con más de 10 fotos sin reportar por persona y hora. | RF02, RF03 |
| `GET` | `/api/v1/location/reverse-geocode` | Público | Obtiene el sector/barrio de Quito a partir de `lat` y `lng`. | RF04 |
| `POST` | `/api/v1/reports` | Opcional (`optionalAuth`) | Crea el reporte final con estado de verificación IA y ubicación georreferenciada. `201` al crear; `200` con `alreadySubmitted: true` si el envío se repite; `403` si la foto es de otra sesión. | RF02, RF03, RF04 |
| `GET` | `/api/v1/user/reports` | `authenticateJWT` | Lista los reportes del usuario (cuenta registrada o sesión anónima). | RF02 |
| `POST` | `/api/v1/user/claim-anonymous-reports` | `authenticateJWT` + `requireRegistered` | Pasa a la cuenta los reportes de la sesión anónima anterior (`{ anonymousToken }`). | RF02 |
| `GET` | `/api/v1/rescuer/reports` | `authenticateJWT` + `requireVerifiedRescuer` | Lista reportes para rescatistas verificados (soporta `?filter=POR_VERIFICAR`). | RF01, RF03 |
| `PATCH` | `/api/v1/rescuer/reports/:id/discard` | `authenticateJWT` + `requireVerifiedRescuer` | Descarta un reporte `POR_VERIFICAR` con el motivo `'no es un animal'`. `409` si no está por verificar o ya fue descartado; `404` si no existe. | RF03 |
| `POST` | `/api/v1/reports/check-duplicates` | Público (Rate Limited) | Busca casos activos cercanos (Haversine, radio y ventana configurables) y los ordena con similitud del coseno de la descripción. | RF06 |
| `GET` | `/api/v1/reports/track/:code` | Público (Rate Limited, `no-store`) | Estado público del caso: gravedad, línea de estados, última nota y ubicación. `404` si el código no existe. | RF08 |
| `GET` | `/api/v1/auth/me` | `authenticateJWT` | Devuelve el perfil con su rol y estado actuales (refleja la verificación sin cerrar sesión). | RF01 |
| `GET` | `/api/v1/admin/accounts` | `authenticateJWT` + `requireAdmin` | Lista rescatistas y fundaciones (`?status=PENDIENTE_VERIFICACION` o `ACTIVO`). | RF01 |
| `PATCH` | `/api/v1/admin/accounts/:id/status` | `authenticateJWT` + `requireAdmin` | Verifica (`ACTIVO`) o retira la verificación (`PENDIENTE_VERIFICACION`) de un rescatista o fundación. | RF01 |
| `PATCH` | `/api/v1/rescuer/reports/:id/status` | `authenticateJWT` + `requireVerifiedRescuer` | Avanza el estado (`EN_RUTA`, `RESCATADO`, `CERRADO`) y registra una nota pública. Solo hacia adelante: retroceder, reabrir un caso cerrado o actualizar un reporte unido a otro caso responde `409`. | RF08 |

