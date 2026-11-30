# AGENTES.MD - Contexto, Requerimientos y Skills del Proyecto

## 1. Información General
- **Proyecto:** Plataforma PWA de Reporte y Rescate Animal en Quito
- **Desarrollador Responsable:** Carlos Puente
- **Arquitectura:** Hexagonal (Ports & Adapters) en Backend (`apps/backend`) | Clean Architecture en el cliente Flutter Web/PWA, Android e iOS (`apps/flutter_app`).

## 2. Requerimientos de Software Activos (RF01 - RF08 / HU01 - HU08)
- **RF01 (HU01 - Registro e Inicio de Sesión con Rol):**
  - Roles: `CIUDADANO`, `RESCATISTA`, `FUNDACION`, `ADMIN`.
  - Si se registra como `RESCATISTA` o `FUNDACION`, exige teléfono y zona de atención (`coverageZone`), y queda en estado `PENDIENTE_VERIFICACION`.
  - Los rescatistas en `PENDIENTE_VERIFICACION` reciben `HTTP 403 Forbidden` al intentar acceder al panel de rescate.
  - Autenticación con Supabase Auth: local (email/password con Bcrypt salt 10 y verificación de correo) y social (Google y Facebook) retornando JWT (ES256), validado en el backend con JWKS. Sesiones anónimas de Supabase para reportar sin cuenta (RF02).
  - El perfil con rol vive en `public.users` (lo crea un trigger sobre `auth.users`; nadie se autoasigna ADMIN). Ver `docs/SUPABASE-CONFIGURACION.md`.
- **RF02 (HU02 - Reporte Rápido con Foto sin Cuenta):**
  - El reporte inicia adjuntando una foto desde cámara o galería/drag-and-drop.
  - No requiere iniciar sesión (público/anónimo).
  - Solo acepta formatos `image/jpeg` e `image/png` (prohibido videos u otros formatos).
  - Muestra recomendaciones de seguridad y permite previsualizar o cambiar la foto antes de continuar.
- **RF03 (HU03 - Validación de Fotos sin Animal con IA):**
  - Al cargar la foto, el backend verifica mediante un puerto de visión (`AnimalDetectionPort`) si contiene un animal.
  - Si no detecta un animal, devuelve advertencia al cliente para mostrar opciones: «Cambiar foto» o «Continuar de todos modos».
  - Si el usuario elige «Continuar de todos modos», el reporte se persiste con estado `POR_VERIFICAR`.
  - El rescatista verificado puede filtrar reportes `POR_VERIFICAR` y descartarlos con el motivo `'no es un animal'`.
- **RF04 (HU04 - Ubicación Georreferenciada del Animal):**
  - Detección automática de la ubicación actual del dispositivo con la API de Geolocalización de HTML5 («Ubicación detectada»).
  - Visor cartográfico con flutter_map sobre OpenStreetMap.
  - Opción «Ajustar en el mapa» con pantalla completa en móvil y pin arrastrable en escritorio.
  - Cálculo y visualización en tiempo real del sector aproximado (barrio/parroquia de Quito) con puerto hexagonal `GeocodingPort` y adaptador `NominatimGeocodingAdapter`.
  - Persistencia de coordenadas (`latitude`, `longitude`) y `sector` confirmado en PostgreSQL/PostGIS.
- **RF05 (HU05 - Indicación de Gravedad y Condición del Animal):**
  - Exige seleccionar un nivel de gravedad («¿Cómo se ve?»): `Estable` (camina bien), `Necesita ayuda` (flaco o cojea) o `Urgente` (herido o en peligro) antes de enviar el reporte.
  - Permite seleccionar opcionalmente una o varias condiciones («¿Qué le pasa?»): `Herido`, `Atropellado`, `Sin comida`, `Atrapado`.
  - Persiste la gravedad y las condiciones en el reporte para el cálculo de prioridad.
- **RF06 (HU06 - Aviso de Posible Duplicado al Reportar):**
  - Al registrar la ubicación, busca reportes cercanos y recientes mediante distancia de Haversine y ventana de tiempo configurables, y calcula la similitud semántica de las descripciones mediante similitud del coseno.
  - Muestra el aviso «¿Es este animal?» con la distancia, el tiempo transcurrido y la descripción del reporte existente.
  - Si el usuario elige «Sí, es el mismo», asocia el reporte al caso existente; si elige «No, es otro», lo crea como caso independiente.
- **RF07 (HU07 - Código de Seguimiento y Confirmación del Reporte):**
  - Genera un código alfanumérico único e irrepetible de 8 a 10 caracteres al enviar el reporte.
  - Persiste el reporte en PostgreSQL y muestra una pantalla de confirmación indicando que los rescatistas cercanos ya pueden verlo.
  - Permite «Copiar código», «Compartir en WhatsApp» (con enlace directo que abre el caso sin pedir el código), «Ver el estado de mi reporte» y «Hacer otro reporte».
- **RF08 (HU08 - Consulta del Estado del Reporte por Código):**
  - Provee una vista pública sin necesidad de iniciar sesión para ingresar el código de seguimiento.
  - Muestra el título, la gravedad, el tiempo transcurrido, la línea de estados (`Reportado`, `En ruta`, `Rescatado`, `Cerrado`), la última nota del rescatista y la ubicación del caso en el mapa.
  - Muestra un mensaje de error claro cuando el código no exista, sin revelar información de otros reportes, y refleja de inmediato los cambios de estado realizados por el rescatista.

## 3. Skills de Agentes (Antigravity / Argon)
- **Skill 1 (`hexagonal-scaffolder`):** Todo caso de uso en `apps/backend` debe separar interfaz del puerto (`application/ports`) de su adaptador (`infrastructure/adapters`).
- **Skill 2 (`security-auditor`):** Verificar que ningún endpoint de rescatista quede expuesto sin los middlewares `authenticateJWT` y `requireVerifiedRescuer`.
- **Skill 3 (`clean-architecture-flutter`):** En `apps/flutter_app`, `domain` es Dart puro (entidades, contratos de repositorio, un caso de uso por archivo); `data` implementa los repositorios y traduce excepciones a `Failure`; `presentation` solo invoca casos de uso. Las dependencias se registran en `core/di/injection_container.dart`. `test/architecture_test.dart` debe pasar.
