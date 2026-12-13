# Documentación de Requerimientos — Huellas UIO (Rescate Animal Quito)

Bienvenido a la documentación técnica y funcional del proyecto **Plataforma Web Georreferenciada con Detección Inteligente de Alertas Duplicadas para el Reporte y Seguimiento de Fauna Urbana en Riesgo (DMQ - Quito)**.

## 1. Información General del Proyecto
- **Proyecto:** Huellas UIO — Plataforma PWA y móvil de Reporte y Rescate Animal en el Distrito Metropolitano de Quito (DMQ)
- **Institución:** Escuela Politécnica Nacional — Escuela de Formación de Tecnólogos (ESFOT)
- **Desarrollador Responsable:** Carlos Daniel Puente Castro
- **Directora:** Ing. Yadira Guissela Franco Rocha
- **Arquitectura Backend:** Arquitectura Hexagonal (*Ports & Adapters*) con Node.js, Express 5, TypeScript 7 y Prisma ORM 6 sobre **Supabase** (PostgreSQL + PostGIS, Auth y Storage).
- **Arquitectura Frontend:** App **Flutter** multiplataforma (Web/PWA, Android, iOS) en `apps/flutter_app` con **Clean Architecture** (capas `domain` / `data` / `presentation`, casos de uso, resultados tipados `Result<T>` e inyección de dependencias con `get_it`) y `flutter_map` sobre OpenStreetMap.

---

> **¿Cómo ejecutarlo?** Ver la [Guía de ejecución local](./GUIA-EJECUCION-LOCAL.md) y la [Configuración de Supabase](./SUPABASE-CONFIGURACION.md): instalación, cuentas de prueba y guion de demostración de RF01–RF13.

---

## 2. Stack Tecnológico Actual

### Backend (`apps/backend`)
| Capa / Función | Tecnología | Detalle |
| :--- | :--- | :--- |
| **Runtime y Lenguaje** | **Node.js** (ESM) + **TypeScript 7** (`tsx`) | Tipado estricto de extremo a extremo y ejecución directa en desarrollo/pruebas. |
| **Framework HTTP y Seguridad** | **Express 5**, `cors`, `express-rate-limit`, `multer`, `zod` | Validación real de firma de imagen JPEG/PNG (máx. 8 MB), cabeceras HTTP de seguridad y limitación de tasa por IP. |
| **Acceso a Datos y Auth** | **Prisma ORM 6**, **`jose`**, **`@supabase/supabase-js`** | Consultas tipadas y SQL PostGIS (`$queryRaw`), verificación de JWT ES256 mediante JWKS de Supabase Auth y manejo de Storage. |
| **Visión Artificial (IA Local)** | **`@huggingface/transformers`** (**CLIP**) | Clasificación *zero-shot* local con el modelo `Xenova/clip-vit-base-patch32` (y modo `mock` opcional para pruebas sin red). |
| **Pruebas Automatizadas** | **`node:test`**, **`supertest`** | Pruebas unitarias de dominio, pruebas de API en memoria e integración real contra PostgreSQL/PostGIS con rollback. |

### Infraestructura en la Nube y Servicios Externos
| Servicio | Tecnología | Uso en el Sistema |
| :--- | :--- | :--- |
| **Base de Datos Geoespacial** | **Supabase PostgreSQL + PostGIS** | Tablas `users`, `reports` (columna `geography(Point, 4326)` generada + índice GIST para `ST_DWithin`), `report_notes`, `photo_uploads`, triggers, RLS y migraciones en `supabase/migrations/`. |
| **Autenticación e Identidad** | **Supabase Auth** + **SMTP Brevo** | Correo + contraseña (`bcrypt`, verificación obligatoria por correo), recuperación de contraseña, OAuth (**Google** y **Facebook**) y sesiones anónimas. |
| **Almacenamiento de Fotos** | **Supabase Storage** | Bucket público `reportes` para imágenes de reportes (con respaldo local `./uploads` únicamente en desarrollo sin `SUPABASE_SECRET_KEY`). |
| **Mapas y Geocodificación** | **OpenStreetMap + Nominatim** | Cartografía libre y geocodificación inversa de barrios/parroquias de Quito (con caché en memoria y estimador local del DMQ). |

### Cliente Multiplataforma (`apps/flutter_app`) y Monorepo
| Capa / Función | Tecnología | Detalle |
| :--- | :--- | :--- |
| **Framework y Arquitectura** | **Flutter** (Web/PWA, Android, iOS) + **Dart** (`^3.13.7`) | **Clean Architecture** (`presentation → domain ← data`) verificada automáticamente por `test/architecture_test.dart`. |
| **Estado, Navegación y DI** | **`provider`**, **`go_router`**, **`get_it`** | Controladores `ChangeNotifier`, rutas limpias (`/seguimiento/:code`, `/casos`, `/cuenta`, `/admin`, `/restablecer`) e inyección de dependencias. |
| **Auth, Red y Persistencia** | **`supabase_flutter`**, **`http`**, **`shared_preferences`** | Integración nativa con Supabase Auth, cliente HTTP hacia la API REST v1 y caché local de sesión/perfil. |
| **Mapas, GPS y Multimedia** | **`flutter_map`**, **`latlong2`**, **`geolocator`**, **`image_picker`**, **`desktop_drop`**, **`url_launcher`** | Visor cartográfico OSM, geolocalización HTML5/nativa, cámara/galería/*drag-and-drop* y compartir enlace por WhatsApp. |
| **Diseño y Tipografía** | **`google_fonts`** (*Plus Jakarta Sans*, *Geist*, *JetBrains Mono*) | Paleta neutra gris perla con píldoras negro grafito, vidrio esmerilado y acentos en verde/terracota/ladrillo. |
| **Gestor de Workspace** | **pnpm** | Administración de dependencias y scripts del monorepo. |

---

## 3. Índice de Requerimientos Funcionales (`RF01` – `RF13`) y No Funcionales

| Código | ID Tesis | Historia de Usuario | Prioridad | Iteración / Sprint | Estado Actual | Documento Detallado |
| :--- | :---: | :--- | :---: | :---: | :---: | :--- |
| **RF01** | `RR-001` | **HU01:** Registro e Inicio de Sesión con Rol | Alta | Sprint 1 | Implementado | [RF01-HU01-autenticacion-y-roles.md](./requerimientos/RF01-HU01-autenticacion-y-roles.md) |
| **RF02** | `RR-002` | **HU02:** Reporte Rápido con Foto sin Necesidad de Cuenta | Muy Alta | Sprint 1 | Implementado | [RF02-HU02-reporte-rapido-con-foto.md](./requerimientos/RF02-HU02-reporte-rapido-con-foto.md) |
| **RF03** | `RR-003` | **HU03:** Validación de Fotos sin Animal con IA | Media | Sprint 2 | Implementado | [RF03-HU03-validacion-ia-animales.md](./requerimientos/RF03-HU03-validacion-ia-animales.md) |
| **RF04** | `RR-004` | **HU04:** Ubicación Georreferenciada del Animal | Muy Alta | Sprint 1 | Implementado | [RF04-HU04-ubicacion-georreferenciada.md](./requerimientos/RF04-HU04-ubicacion-georreferenciada.md) |
| **RF05** | `RR-005` | **HU05:** Indicación de Gravedad y Condición del Animal | Alta | Sprint 1 | Implementado | [RF05-HU05-gravedad-y-condicion-animal.md](./requerimientos/RF05-HU05-gravedad-y-condicion-animal.md) |
| **RF06** | `RR-006` | **HU06:** Aviso de Posible Duplicado al Reportar | Muy Alta | Sprint 2 | Implementado | [RF06-HU06-aviso-posible-duplicado.md](./requerimientos/RF06-HU06-aviso-posible-duplicado.md) |
| **RF07** | `RR-007` | **HU07:** Código de Seguimiento y Confirmación del Reporte | Alta | Sprint 2 | Implementado | [RF07-HU07-codigo-seguimiento-y-confirmacion.md](./requerimientos/RF07-HU07-codigo-seguimiento-y-confirmacion.md) |
| **RF08** | `RR-008` | **HU08:** Consulta del Estado del Reporte por Código | Alta | Sprint 2 | Implementado | [RF08-HU08-consulta-estado-por-codigo.md](./requerimientos/RF08-HU08-consulta-estado-por-codigo.md) |
| **RF09** | `RR-009` | **HU09:** Panel de Rescate con Priorización de Casos | Muy Alta | Sprint 3 | Implementado | [RF09-HU09-panel-rescate-priorizacion.md](./requerimientos/RF09-HU09-panel-rescate-priorizacion.md) |
| **RF10** | `RR-010` | **HU10:** Revisión y Unión de Posibles Duplicados | Alta | Sprint 3 | Implementado | [RF10-HU10-revision-union-duplicados.md](./requerimientos/RF10-HU10-revision-union-duplicados.md) |
| **RF11** | `RR-011` | **HU11:** Atención del Caso, Cambio de Estado y Bitácora | Alta | Sprint 3 | Implementado | [RF11-HU11-atencion-caso-estado-bitacora.md](./requerimientos/RF11-HU11-atencion-caso-estado-bitacora.md) |
| **RF12** | `RR-012` | **HU12:** Indicadores Operativos y Parametrización de Umbrales | Media | Sprint 3 | Implementado | [RF12-HU12-indicadores-parametrizacion-admin.md](./requerimientos/RF12-HU12-indicadores-parametrizacion-admin.md) |
| **RF13** | `RR-013` | **HU13:** Gestión de Usuarios y Roles | Media | Sprint 3 | Implementado | [RF13-HU13-gestion-usuarios-roles-admin.md](./requerimientos/RF13-HU13-gestion-usuarios-roles-admin.md) |
| **RNF** | — | Requerimientos No Funcionales, Arquitectura y API | Alta | Transversal | Implementado | [requerimientos-no-funcionales-y-arquitectura.md](./requerimientos/requerimientos-no-funcionales-y-arquitectura.md) |

---

## 4. Resumen de Funcionalidades por Requerimiento

1. **RF01 (`RR-001` / `HU01`) — Registro e Inicio de Sesión con Rol:**
   - Roles `CIUDADANO`, `RESCATISTA`, `FUNDACION` y `ADMIN`.
   - Cuentas de rescate requieren teléfono y zona de atención (`coverageZone`) e inician en estado `PENDIENTE_VERIFICACION` con bloqueo `HTTP 403` al panel de rescate hasta su validación en `/admin`.
   - Autenticación con **Supabase Auth**: correo y contraseña (`bcrypt` + `JWT` ES256) con verificación del correo, social (`Google`, `Facebook`) y sesiones anónimas para reportar sin cuenta. Configuración en [SUPABASE-CONFIGURACION.md](./SUPABASE-CONFIGURACION.md).

2. **RF02 (`RR-002` / `HU02`) — Reporte Rápido con Foto sin Cuenta:**
   - Captura anónima o identificada iniciando con una fotografía desde cámara (`image_picker`, cámara trasera), galería o arrastre de archivos (`desktop_drop`).
   - Acepta exclusivamente `image/jpeg` e `image/png` validados por firma real (*magic bytes*, hasta 8 MB), mostrando recomendaciones de seguridad y previsualización antes del formulario.

3. **RF03 (`RR-003` / `HU03`) — Validación de Fotos sin Animal con IA:**
   - Verificación con modelo de visión local **CLIP** (`SmartVisionAdapter` implementando `AnimalDetectionPort`) y persistencia del veredicto en `photo_uploads` (`PrismaPhotoUploadRepository`).
   - Advertencia con opciones «Cambiar foto» o «Continuar de todos modos» (marcando el caso como `POR_VERIFICAR`) y opción de descarte por rescatistas verificados.

4. **RF04 (`RR-004` / `HU04`) — Ubicación Georreferenciada del Animal:**
   - Detección automática con `geolocator` (API de Geolocalización HTML5 en web y GPS nativo en Android/iOS, etiquetada como «Ubicación detectada») y visor **flutter_map / OpenStreetMap** con pin movible (pantalla completa en móvil).
   - Geocodificación inversa del sector/barrio de Quito (`NominatimGeocodingAdapter` implementando `GeocodingPort`) y persistencia de coordenadas junto con la columna **PostGIS** `location` (`geography(Point, 4326)`).

5. **RF05 (`RR-005` / `HU05`) — Indicación de Gravedad y Condición del Animal:**
   - Selección obligatoria del nivel de gravedad («¿Cómo se ve?»): `Estable` (camina bien), `Necesita ayuda` (flaco o cojea) o `Urgente` (herido o en peligro).
   - Selección opcional de una o varias condiciones («¿Qué le pasa?»): `Herido`, `Atropellado`, `Sin comida`, `Atrapado`.
   - Persistencia en el reporte para el cálculo de prioridad en la bandeja del rescatista.

6. **RF06 (`RR-006` / `HU06`) — Aviso de Posible Duplicado al Reportar:**
   - Preselección espacial con **PostGIS** (`ST_DWithin`) y ventana de tiempo configurables, seguida de distancia exacta de **Haversine** y **similitud del coseno** sobre las descripciones.
   - Muestra el aviso «¿Es este animal?» con distancia, tiempo transcurrido y descripción (sin exponer el `trackingCode` ajeno), permitiendo asociar el reporte a casos abiertos («Sí, es el mismo») o crearlo como caso independiente («No, es otro»); rechaza con `409` asociar a casos cerrados o descartados.

7. **RF07 (`RR-007` / `HU07`) — Código de Seguimiento y Confirmación del Reporte:**
   - Generación de un código alfanumérico único e irrepetible de **10 caracteres** (sin caracteres ambiguos) al completar el reporte.
   - Pantalla de confirmación con opciones para copiar el código, compartir enlace directo por **WhatsApp**, «Ver el estado de mi reporte» y «Hacer otro reporte».

8. **RF08 (`RR-008` / `HU08`) — Consulta del Estado del Reporte por Código:**
   - Vista pública sin inicio de sesión para consultar el avance ingresando el código de seguimiento, con refresco automático cada **20 segundos** (`Cache-Control: no-store`).
   - Muestra título, gravedad, tiempo transcurrido, línea de estados (`Reportado`, `En ruta`, `Rescatado`, `Cerrado`), última nota del rescatista y ubicación en el mapa, o un error claro (`404`) si el código no existe.

9. **RF09 (`RR-009` / `HU09`) — Panel de Rescate con Priorización Multicriterio:**
   - Ordenamiento mediante Modelo de Suma Ponderada (WSM) con gravedad/condiciones, envejecimiento dinámico (24 h) y distancia al rescatista (`computeMulticriteriaPriority`), usando los pesos vigentes de `system_config`.

10. **RF10 (`RR-010` / `HU10`) — Revisión y Unión de Posibles Duplicados:**
    - Pestaña «Posibles duplicados» con pares cercanos y similares (`findDuplicatePairs`), mostrando distancia, diferencia de tiempo y similitud textual, con acciones «Unir reportes» (`POST /rescuer/duplicates/merge`) y «Son distintos» (`POST /rescuer/duplicates/dismiss` persistido en `dismissed_duplicate_pairs`).

11. **RF11 (`RR-011` / `HU11`) — Atención del Caso, Cambio de Estado y Bitácora:**
    - Autoasignación (`PATCH /rescuer/reports/:id/assign`), filtro «Asignados», cambio de estado (`Reportado → En ruta → Rescatado → Cerrado`), descarte de falsos positivos (`POR_VERIFICAR`) y registro de notas inmutables sin cambiar el estado (`POST /rescuer/reports/:id/notes`), visibles en la consulta pública.

12. **RF12 (`RR-012` / `HU12`) — Indicadores Operativos y Parametrización de Umbrales:**
    - Métricas reales en `/admin` (`GET /admin/metrics`: tiempo medio de atención, casos resueltos, duplicados detectados, alertas críticas abiertas, top sectores) y formulario persistido en `system_config` (`PATCH /admin/config`) para radio, ventana, umbral de similitud y pesos (`w1, w2, w3`).

13. **RF13 (`RR-013` / `HU13`) — Gestión de Usuarios y Roles:**
    - Tabla y tarjetas de usuarios en `/admin` con verificación/revocación de rescatistas y edición de roles (`PATCH /admin/accounts/:id/role`), protegida con `authenticateJWT` + `requireAdmin`.
