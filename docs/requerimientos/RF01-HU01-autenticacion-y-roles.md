# RF01 (HU01) — Registro e Inicio de Sesión con Rol

## 1. Descripción General
- **ID Requerimiento:** RF01
- **Historia de Usuario:** HU01 — Registro e Inicio de Sesión con Rol
- **Prioridad:** Alta
- **Estado:** Implementado

> **Como** usuario de la plataforma (ciudadano, rescatista independiente o fundación),  
> **quiero** registrarme e iniciar sesión seleccionando mi rol dentro del sistema,  
> **para** acceder a las funcionalidades correspondientes a mi perfil y garantizar que solo rescatistas/fundaciones verificados gestionen alertas críticas.

---

## 2. Reglas de Negocio y Especificación Funcional

1. **Roles del Sistema (`Role`):**
   - `CIUDADANO`: Usuario que reporta y da seguimiento a sus propios reportes. Su cuenta se activa inmediatamente (`ACTIVO`).
   - `RESCATISTA`: Rescatista certificado o independiente en Quito.
   - `FUNDACION`: Organización o albergue de protección animal.
   - `ADMIN`: Administrador de la plataforma.

2. **Requisitos Adicionales para Rescatistas y Fundaciones:**
   - Durante el registro con rol `RESCATISTA` o `FUNDACION`, el sistema exige obligatoriamente:
     - **Teléfono de contacto** (`phone`).
     - **Zona de atención en Quito** (`coverageZone`, ej. *Norte - La Carolina, Calderón*).
   - Las cuentas creadas bajo estos roles inician con estado `PENDIENTE_VERIFICACION`.

3. **Control de Acceso según Estado de Verificación (`AccountStatus`):**
   - Los usuarios en estado `PENDIENTE_VERIFICACION` pueden iniciar sesión y consultar el estado de su cuenta, pero **no pueden acceder al panel de rescate ni ejecutar acciones exclusivas de rescatistas**.
   - Cualquier intento de acceso a rutas protegidas de rescate por parte de una cuenta en `PENDIENTE_VERIFICACION` o con rol `CIUDADANO` retorna `HTTP 403 Forbidden`.

4. **Mecanismos de Autenticación:**
   - **Proveedor de identidad:** **Supabase Auth** (proyecto `HuellasUIO`). Las contraseñas se guardan con `bcrypt` (costo 10) y las sesiones son **JWT firmados con ES256**. El backend valida cada JWT con las claves públicas del proyecto (JWKS, librería `jose`) sin compartir secretos, y lee el rol y el estado del perfil en `public.users`.
   - **Autenticación Local:** Correo electrónico y contraseña de al menos **8 caracteres**, con **verificación del correo**: Supabase envía (por SMTP de Brevo) un enlace de confirmación y no permite iniciar sesión hasta abrirlo. La app ofrece «Reenviar correo de confirmación».
   - **Perfil con rol:** al registrarse, el trigger `on_auth_user_created_huellas` crea el perfil en `public.users` con el rol pedido; solo acepta `CIUDADANO`, `RESCATISTA` o `FUNDACION` (nunca `ADMIN`) y deja a rescatistas y fundaciones en `PENDIENTE_VERIFICACION`.
   - **Sesión Extendida (`rememberMe`):** Supabase renueva la sesión automáticamente; la app la cierra a las `24h` por defecto o a los `30d` con «Recordarme».
   - **Autenticación Social:** `GOOGLE` y `FACEBOOK` mediante Supabase Auth (OAuth; el correo lo verifica el proveedor). La primera vez se aplica el rol elegido con `POST /api/v1/auth/profile`; si es `RESCATISTA` o `FUNDACION`, exige teléfono y zona. Después el rol ya no cambia.
   - **Recuperación de Contraseña:** Supabase envía por correo un enlace de un solo uso que abre `/restablecer` con una sesión temporal para elegir la nueva contraseña. La respuesta es la misma exista o no el correo.
   - **Sesión anónima (apoyo a RF02):** quien reporta sin cuenta recibe una sesión anónima de Supabase; no puede elegir rol ni entrar a paneles (`403`). Al iniciar sesión en el mismo dispositivo, sus reportes pasan a su cuenta (`POST /api/v1/user/claim-anonymous-reports`).

---

5. **Verificación por el Administrador:**
   - El administrador (`ADMIN`, creado con `pnpm seed` desde `ADMIN_EMAIL` / `ADMIN_PASSWORD`, o promovido con SQL desde el panel de Supabase) revisa los datos de rescatistas y fundaciones en la ruta privada `/admin` y los pasa a `ACTIVO`, o retira su verificación.
   - El rescatista no necesita volver a registrarse ni cerrar sesión: al abrir la app (o con «Ya me verificaron, actualizar») se consulta `GET /api/v1/auth/me`, que devuelve el estado actual del perfil.
   - Ningún usuario puede autoasignarse el rol `ADMIN` (ni por registro ni por login social).

---

## 3. Criterios de Aceptación

- **CA01 — Registro de Ciudadano:** Al registrarse con rol `CIUDADANO` proporcionando nombre, correo y contraseña, la cuenta queda en estado `ACTIVO`; tras confirmar el correo, el inicio de sesión devuelve un JWT válido.
- **CA02 — Validación de Campos para Rescatista/Fundación:** Si un usuario intenta registrarse como `RESCATISTA` o `FUNDACION` sin enviar `phone` o `coverageZone`, el backend rechaza la solicitud con `HTTP 400 Bad Request`.
- **CA03 — Estado Pendiente de Verificación:** Al completar el registro como `RESCATISTA` o `FUNDACION`, la cuenta se almacena con estado `PENDIENTE_VERIFICACION`.
- **CA04 — Bloqueo de Panel de Rescate a No Verificados:** Si un rescatista con estado `PENDIENTE_VERIFICACION` intenta consultar o descartar reportes en `/api/v1/rescuer/reports`, el middleware `requireVerifiedRescuer` responde con `HTTP 403 Forbidden`.
- **CA05 — Correo Único:** Si se intenta registrar un correo previamente existente, la app informa «Este correo ya está registrado» (Supabase Auth mantiene el correo único).
- **CA06 — Verificación por Administrador:** Solo una cuenta `ADMIN` activa puede listar y verificar rescatistas/fundaciones (`/api/v1/admin/*`); cualquier otro rol recibe `HTTP 403`. La verificación y su retiro se aplican de inmediato: los middlewares leen el estado actual de la cuenta, no el guardado en el JWT.
- **CA07 — Sesión Verificada:** Un JWT falso, de otro proyecto, caducado o revocado recibe `HTTP 401`. En el primer ingreso social, el rol `ADMIN` se rechaza (`400`) y el rol elegido no se puede cambiar después.
- **CA08 — Recuperación de Contraseña:** El enlace del correo permite fijar una nueva contraseña una sola vez.
- **CA09 — Verificación de Correo:** Una cuenta registrada con correo no puede iniciar sesión hasta abrir el enlace de confirmación; la app muestra el motivo y permite reenviar el correo.

---

## 4. Componentes Técnicos Relacionados

- **Supabase (`supabase/migrations/`, ver [SUPABASE-CONFIGURACION.md](../SUPABASE-CONFIGURACION.md)):**
  - Supabase Auth: correo + contraseña con verificación, Google/Facebook, sesiones anónimas y recuperación de contraseña (correos por SMTP de Brevo).
  - Tabla `public.users` (perfil 1:1 con `auth.users`), enumeraciones `Role` y `AccountStatus`.
  - Triggers `on_auth_user_created_huellas` (crea el perfil, nunca `ADMIN`) y `on_auth_user_updated_huellas` (sincroniza correo, confirmación y conversión de anónimo a registrado).
  - RLS: la Data API no puede escribir perfiles; cada usuario solo lee el suyo.
- **Backend (`apps/backend/src/`):**
  - `domain/user.ts`: roles, estado inicial y datos de contacto obligatorios.
  - `application/use-cases/auth/`: `GetCurrentProfile`, `CompleteProfile` (rol en el primer ingreso social); `reports/ClaimAnonymousReports`.
  - `application/ports/`: `UserRepositoryPort`, `SecurityPorts` (`AccessTokenVerifierPort`).
  - `infrastructure/adapters/`: `SupabaseJwtVerifier` (JWKS/ES256 con `jose`), `PrismaUserRepository`.
  - `infrastructure/http/middlewares/auth.middleware.ts`: `authenticateJWT`, `optionalAuth`, `requireRegistered`, `requireVerifiedRescuer`, `requireAdmin`.
  - Rutas: `GET /api/v1/auth/me`, `POST /api/v1/auth/profile`, `POST /api/v1/user/claim-anonymous-reports`.
- **App Flutter (`apps/flutter_app/lib/features/auth/`):**
  - `domain/usecases/`: `LoginUser`, `RegisterUser` (exige teléfono y zona de atención a rescatistas y fundaciones), `SocialLogin`, `ResendConfirmationEmail`, `RequestPasswordReset`, `ResetPassword`, `RestoreSession`, `RefreshSession`, `LogoutUser`, `WatchAuthEvents`.
  - `data/`: `SupabaseAuthDataSource` (Supabase Auth; también provee el token al cliente HTTP y abre la sesión anónima), `AuthRemoteDataSource` (perfil en el backend), `AuthLocalDataSource` (perfil en caché y rol pendiente del login social) y `AuthRepositoryImpl`.
  - `presentation/controllers/session_controller.dart`: una sola acción de cuenta a la vez (evita dobles envíos) y atención de los enlaces del correo.
  - `presentation/widgets/google_sign_in_button.dart`: botones de Google y Facebook (activos por defecto; se ocultan con `--dart-define=SOCIAL_PROVIDERS=`).
  - `presentation/pages/reset_password_page.dart`: pantalla `/restablecer` del enlace de recuperación.
  - `features/admin/`: `GetManagedAccounts`, `VerifyAccount`, `RevokeVerification` y la página privada `/admin` (protegida en el router y en el backend).
  - `presentation/pages/auth_page.dart`: selección de perfil, formulario dinámico según rol, accesos de prueba (*seed*), login social y vista «Mi cuenta». El `403` del panel se muestra como `ForbiddenFailure` en `features/cases`.

