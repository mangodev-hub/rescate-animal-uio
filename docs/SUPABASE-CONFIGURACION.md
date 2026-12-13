# Configuración de Supabase — Huellas UIO

**Proyecto Supabase:** `HuellasUIO` · ref `lcmgopunwrtdhuxdwfjk` · región `us-east-2`

Esta guía reúne lo que vive en Supabase (base de datos, autenticación y fotos) y los pasos que
se hacen **una sola vez en el dashboard**, porque no se pueden automatizar desde el código.

---

## 1. Qué hace Supabase en el sistema

```
 App Flutter ──(registro, login, sesión anónima, enlaces del correo)──► Supabase Auth
     │                                                                       │ JWT (ES256)
     └──HTTP + Bearer JWT──► Backend Express (hexagonal) ──Prisma──► Supabase Postgres + PostGIS
                                   │                                  (users, reports, report_notes,
                                   │                                   photo_uploads + triggers + RLS)
                                   ├──secret key──► Supabase Storage (bucket «reportes»)
                                   ├──► CLIP (IA local) · Nominatim (barrio)
                                   └──JWKS──► valida el JWT de Supabase sin secretos compartidos
```

| Pieza | Responsable | Detalle |
| :-- | :-- | :-- |
| Identidad (correo + contraseña, Google, Facebook, anónimo) | **Supabase Auth** | Contraseñas con bcrypt (costo 10), JWT firmado con ES256, verificación de correo y recuperación de contraseña por correo (SMTP de Brevo). |
| Perfil de la app (rol, verificación, teléfono, zona) | **Tabla `public.users`** | La crea el trigger `on_auth_user_created_huellas` al registrarse. Nadie puede autoasignarse `ADMIN`. |
| Reglas de negocio (RF01–RF08) | **Backend** | Lee y escribe con Prisma (rol `postgres`). Valida el JWT con las claves públicas del proyecto (JWKS). |
| Fotos de los reportes | **Storage, bucket `reportes`** | Público para lectura, solo JPG/PNG de hasta 8 MB. Solo el backend sube y borra. |
| Data API (`/rest/v1`) | Cerrada | RLS activo en todas las tablas, sin políticas de escritura. Cada usuario solo puede leer su propio perfil. |

### Migraciones aplicadas (`supabase/migrations/`)

| Archivo | Contenido |
| :-- | :-- |
| `20261116010200_huellas_uio_01_tables.sql` | PostGIS, enums, tablas `users`, `reports` (con columna `location` calculada e índice GIST), `report_notes`, `photo_uploads`, restricciones e índices, RLS. |
| `20261116010218_huellas_uio_02_triggers.sql` | Triggers: perfil al registrarse, sincronización de correo / confirmación / anónimo → registrado, `linked_reports_count` (RF06), `updated_at`. Perfiles para las 24 cuentas que ya existían. |
| `20261116010300_huellas_uio_03_storage.sql` | Bucket `reportes`. |
| `20261121151500_huellas_uio_04_fix_new_user_trigger.sql` | Corrige `handle_new_auth_user()` agregando `created_at` en UTC para registros de correo, OAuth y sesiones anónimas. |

> Las tablas del proyecto anterior (`perfiles`, `mascotas`, `chats`…) y el bucket `Mascotas` se
> conservaron intactos.

---

## 2. Pasos en el dashboard (una sola vez, ~10 minutos)

Dashboard: <https://supabase.com/dashboard/project/lcmgopunwrtdhuxdwfjk>

### 2.1 Ejecutar el SQL de permisos y mantenimiento
**SQL Editor** → pegar y ejecutar [`supabase/manual/01_permisos_y_mantenimiento.sql`](../supabase/manual/01_permisos_y_mantenimiento.sql).

Desactiva el trigger del proyecto anterior, cierra permisos de la Data API y programa la limpieza
diaria de sesiones anónimas antiguas (pg_cron). Se puede ejecutar más de una vez.

### 2.2 Autenticación — proveedores
**Authentication → Sign In / Providers**

- **Email**: activado, con **Confirm email** activado.
- **Allow anonymous sign-ins**: activado (reportes sin cuenta, RF02).
- *Opcional:* **Password Requirements** → mínimo 8 caracteres (la app ya lo exige) y
  **Leaked password protection** (lo recomienda el Security Advisor).

### 2.3 Correo con Brevo (SMTP)
**Authentication → Emails → SMTP Settings** → *Enable Custom SMTP*

| Campo | Valor |
| :-- | :-- |
| Sender email | Un remitente **verificado** en Brevo (Senders, Domains & Dedicated IPs → Senders) |
| Sender name | `Huellas UIO` |
| Host | `smtp-relay.brevo.com` |
| Port | `587` |
| Username | Tu **login SMTP** de Brevo (Brevo → SMTP & API → pestaña SMTP; tiene la forma `xxxx@smtp-brevo.com`) |
| Password | La **clave SMTP** de Brevo (`xsmtpsib-…`) |

Después, en **Authentication → Rate Limits**, sube *Rate limit for sending emails* (por defecto
es bajo) a un valor cómodo para las pruebas, p. ej. 60 por hora.

> **Seguridad:** la clave SMTP solo se guarda en Supabase. No va en el repositorio ni en el `.env`
> del backend (el backend ya no envía correos). Si la clave se compartió por chat, genera una
> nueva en Brevo y reemplázala aquí.

*Opcional — plantillas en español* (**Authentication → Emails → Templates**):

- *Confirm signup* — Asunto: `Confirma tu cuenta en Huellas UIO`
  ```html
  <h2>¡Bienvenido a Huellas UIO!</h2>
  <p>Confirma tu correo para activar tu cuenta:</p>
  <p><a href="{{ .ConfirmationURL }}">Confirmar mi correo</a></p>
  <p>Si no creaste esta cuenta, ignora este mensaje.</p>
  ```
- *Reset password* — Asunto: `Restablece tu contraseña · Huellas UIO`
  ```html
  <p>Recibimos una solicitud para restablecer tu contraseña.</p>
  <p><a href="{{ .ConfirmationURL }}">Elegir una nueva contraseña</a></p>
  <p>Si no fuiste tú, ignora este correo: tu contraseña actual sigue funcionando.</p>
  ```

### 2.4 URLs de retorno
**Authentication → URL Configuration**

- **Site URL**: la URL pública de la app web. Para las pruebas locales: `http://localhost:8080`.
- **Redirect URLs** (agregar todas):
  - `http://localhost:8080/**`
  - `io.huellasuio.app://login-callback/` (Android/iOS, regreso de Google/Facebook)
  - La URL de producción cuando exista, p. ej. `https://huellas-uio.web.app/**`

### 2.5 Claves para el backend
- **Settings → API Keys → Secret keys** → copiar la `sb_secret_…` → `SUPABASE_SECRET_KEY` en
  `apps/backend/.env`. **Nunca** va en la app Flutter.
- Botón **Connect** (arriba) → **Session pooler** → copiar la cadena y poner tu contraseña de la
  base → `DATABASE_URL` en `apps/backend/.env`. Si no la recuerdas: **Settings → Database → Reset
  database password**. Si la contraseña tiene `@ : / ? # %`, codifícala para URL.

La app Flutter ya trae la URL y la *publishable key* del proyecto (son públicas por diseño).

### 2.6 Google y Facebook
En este proyecto **ya están habilitados** (configurados en el proyecto anterior), así que la app
muestra ambos botones. Verifica en **Authentication → Sign In / Providers → Google / Facebook**
que el *Client ID* y el *Secret* sigan vigentes, y que en Google Cloud y en Meta la URL de retorno
autorizada sea `https://lcmgopunwrtdhuxdwfjk.supabase.co/auth/v1/callback`.
Para ocultar los botones: `--dart-define=SOCIAL_PROVIDERS=` (o solo `google`).

---

## 3. Primer arranque

```bash
cd apps/backend
pnpm install
pnpm prisma generate
pnpm seed      # cuentas de prueba confirmadas + ADMIN_EMAIL del .env (usa la secret key)
pnpm dev
```

El backend muestra `Conexión con la base de datos de Supabase: OK`. Si dice lo contrario, revisa
`DATABASE_URL`.

**Administrador sin seed:** regístrate en la app, confirma el correo y ejecuta en el SQL Editor:

```sql
update public.users set role = 'ADMIN', status = 'ACTIVO', profile_completed = true
 where email = 'tu-correo@ejemplo.com';
```

---

## 4. Control de peticiones repetidas

Una persona puede tocar dos veces un botón, cambiar de foto varias veces o quedarse sin red a
mitad de un envío. El sistema lo controla en tres capas:

| Situación | App (Flutter) | Backend | Base de datos |
| :-- | :-- | :-- | :-- |
| Elige otra foto mientras la anterior sube | Solo cuenta la última; la respuesta vieja se descarta (`ReportController`) | — | — |
| Sube muchas fotos sin reportar | Las fotos de cámara se reducen a 1600 px | Máximo **10 fotos pendientes por persona por hora** (`429`); límite por IP de 10 subidas/min | `photo_uploads` registra quién subió cada foto (`user:<id>` o hash de IP) |
| Fotos que nunca se usan | — | Se borran de Storage cada 15 min cuando pasan **2 h** sin reporte (`CleanupOrphanPhotos`) | Índice parcial sobre fotos pendientes |
| Doble toque en «Enviar reporte» o reintento por red | El botón se ignora mientras hay un envío en curso | La foto se **reserva de forma atómica** (`UPDATE … WHERE consumed_at IS NULL`); el segundo envío recibe el **mismo reporte** (`200`, `alreadySubmitted: true`) | Índice único `reports_photo_url_key`: una foto, un reporte |
| Usar la foto de otra persona | — | `403` si la foto se subió desde otra sesión | — |
| Doble toque en «Ingresar» / «Crear cuenta» | `SessionController` ejecuta una sola acción de cuenta a la vez | — | Supabase Auth limita intentos por IP |
| Varias pantallas piden sesión anónima a la vez | Se hace **una sola** petición `signInAnonymously` | — | Limpieza diaria de anónimos de más de 30 días sin reportes |
| El token venció justo antes de una petición | Se renueva antes de enviarla (una sola renovación compartida) | Si Supabase no responde al validar, `503` (no cierra la sesión) | — |

Los valores se ajustan en `apps/backend/.env`: `PHOTO_TTL_MINUTES`, `MAX_PENDING_PHOTOS_PER_HOUR`,
`PHOTO_CLEANUP_INTERVAL_MINUTES`. Detrás de un proxy o túnel (Render, Railway, ngrok) usa
`TRUST_PROXY=1` para que el límite por IP use la IP real de cada persona.

---

## 5. Sesión anónima (RF02)

- Al subir la primera foto sin haber iniciado sesión, la app abre una **sesión anónima** de Supabase.
  En la base existe como un perfil `CIUDADANO` con `is_anonymous = true`.
- Sus reportes quedan ligados a esa sesión (límites por persona, «Mis casos» del dispositivo).
- Si después **inicia sesión o se registra** en el mismo dispositivo, la app envía el token anónimo a
  `POST /api/v1/user/claim-anonymous-reports` y sus reportes pasan a la cuenta.
- Una sesión anónima no puede elegir rol ni entrar al panel de rescate ni al de administración (`403`).
- Si las sesiones anónimas están deshabilitadas en Supabase, el reporte sigue funcionando: el
  backend lo atribuye por un hash de la IP.
