# Guía de ejecución local — Huellas UIO

**Proyecto:** Plataforma de reporte y rescate animal en el DMQ (Quito)
**Autor:** Carlos Daniel Puente Castro — ESFOT, Escuela Politécnica Nacional
**Directora:** Ing. Yadira Guissela Franco Rocha

Esta guía explica cómo levantar el sistema completo en un computador personal y cómo recorrer
los requerimientos **RF01–RF08** durante una demostración.

---

## 1. Qué se va a ejecutar

| Pieza | Tecnología | Dirección |
| :-- | :-- | :-- |
| **Supabase** (nube) | PostgreSQL + PostGIS, Auth (correo, anónimo, Google/Facebook) y Storage de fotos | proyecto `HuellasUIO` |
| **Backend (API REST)** | Node.js + Express + Prisma, arquitectura hexagonal, IA CLIP local | `http://localhost:3000` |
| **Aplicación** | Flutter (Web/PWA, Android, iOS), Clean Architecture | `http://localhost:8080` |

```
 Navegador / teléfono ──► App Flutter ──HTTP/JSON + JWT──► Backend Node ──► Supabase Postgres + Storage
          │                                                    │
          └── registro / login / sesión anónima ──► Supabase Auth ◄── valida el JWT (JWKS)
                                                               │
                                                               ├─► Modelo de IA CLIP (detección de animal)
                                                               └─► Nominatim / OpenStreetMap (barrio de Quito)
```

---

## 2. Requisitos previos (instalar una sola vez)

| Herramienta | Versión usada | Verificar con |
| :-- | :-- | :-- |
| [Node.js](https://nodejs.org/) | 24.x | `node -v` |
| [pnpm](https://pnpm.io/installation) | 11.x | `pnpm -v` |
| [Flutter SDK](https://docs.flutter.dev/get-started/install) | 3.47 (canal stable) | `flutter --version` |
| Google Chrome o Microsoft Edge | reciente | — |

> Se necesita conexión a internet (Supabase, la primera descarga del modelo de IA y los mapas).
>
> **Antes de la primera ejecución** completa la [configuración de Supabase](./SUPABASE-CONFIGURACION.md):
> correo con Brevo, sesiones anónimas, URLs de retorno y las dos claves del backend.

---

## 3. Puesta en marcha paso a paso

Todos los comandos se ejecutan desde la carpeta raíz del proyecto (`rescate-animal-uio/`), salvo que se indique otra.

### Paso 1 — Configurar el backend

```bash
cd apps/backend
cp .env.example .env        # en Windows (PowerShell): Copy-Item .env.example .env
```

Completar en `.env` los dos valores marcados con `[ ]` (ver [SUPABASE-CONFIGURACION.md §2.5](./SUPABASE-CONFIGURACION.md)) y la cuenta de administrador:

```env
DATABASE_URL="postgresql://postgres.lcmgopunwrtdhuxdwfjk:<CONTRASEÑA>@aws-1-us-east-2.pooler.supabase.com:5432/postgres"
SUPABASE_SECRET_KEY="sb_secret_..."
ADMIN_EMAIL="tu-correo@ejemplo.com"
ADMIN_PASSWORD="una-clave-de-8-o-mas-caracteres"
```

La base de datos ya está creada en Supabase (tablas, triggers, RLS y bucket de fotos): **no hay que
ejecutar migraciones** ni usar Docker.

### Paso 2 — Instalar dependencias y crear las cuentas de prueba

```bash
cd ../..                    # volver a la raíz
pnpm install

cd apps/backend
npx prisma generate         # genera el cliente de base de datos
pnpm seed                   # cuentas de prueba (ya confirmadas) y la de administrador (ADMIN_EMAIL)
```

### Paso 3 — Google y Facebook

Ya están habilitados en Supabase y la app muestra ambos botones (ver
[SUPABASE-CONFIGURACION.md §2.6](./SUPABASE-CONFIGURACION.md)). Para ocultarlos:
`--dart-define=SOCIAL_PROVIDERS=`.

### Paso 4 — Iniciar el backend

```bash
pnpm dev
```

Debe mostrar:

```
Servidor Backend Rescate Animal Quito corriendo en http://localhost:3000
Supabase: https://lcmgopunwrtdhuxdwfjk.supabase.co
Conexión con la base de datos de Supabase: OK
Cargando modelo IA local CLIP (Xenova/clip-vit-base-patch32)...
Modelo IA CLIP listo en memoria.
```

> La **primera vez** descarga el modelo de IA CLIP, lo que puede tardar unos minutos. Las siguientes
> ejecuciones lo cargan desde disco. Si no hay internet, se puede usar `ANIMAL_DETECTOR=mock` en `.env`
> (la IA queda simulada y considera que toda foto contiene un animal).

Deje esta terminal abierta.

### Paso 5 — Iniciar la aplicación Flutter (en otra terminal)

```bash
cd apps/flutter_app
flutter pub get
flutter run -d chrome --web-port 8080 --dart-define=API_URL=http://localhost:3000
```

La URL y la *publishable key* de Supabase y los botones de Google/Facebook ya vienen configurados en la app.

Se abre el navegador en `http://localhost:8080`. Con Edge se usa `-d edge` en lugar de `-d chrome`.
Usa el puerto **8080**: es el que está autorizado en Supabase para los enlaces de los correos.

---

## 4. Cuentas de prueba

Creadas por `pnpm seed` en Supabase Auth, ya confirmadas (contraseña de todas: **`HuellasDemo2026`**,
o la de `SEED_DEMO_PASSWORD`).

Para que la pantalla **Cuenta** muestre los botones «Accesos de prueba» (llenan el formulario
automáticamente), inicia la app con la contraseña de demostración:

```bash
flutter run -d chrome --web-port 8080 --dart-define=API_URL=http://localhost:3000 --dart-define=DEMO_PASSWORD=HuellasDemo2026
```

> **Seguridad:** sin `DEMO_PASSWORD` la app no muestra esos accesos ni incluye ninguna contraseña.
> Nunca la uses en el build de producción. En producción el seed exige un `SEED_DEMO_PASSWORD` propio
> (rechaza la clave por defecto), porque crea un rescatista verificado.

| Correo | Rol | Estado | Para demostrar |
| :-- | :-- | :-- | :-- |
| `ciudadano@quito.ec` | Ciudadano | Activo | Reportes vinculados a una cuenta, «Mis casos» |
| `rescatista@quito.ec` | Rescatista | Activo (verificado) | Panel de rescate, descarte, cambio de estado |
| `pendiente@quito.ec` | Rescatista | Pendiente de verificación | Bloqueo `403` del panel |
| `ADMIN_EMAIL` del `.env` | Administrador | Activo | Verificación de cuentas en `/admin` |

> Las cuentas `@quito.ec` no reciben correos (son ficticias). Para probar la verificación de correo
> y la recuperación de contraseña usa un correo real.

---

## 5. Guion sugerido de demostración (RF01–RF08)

| # | Requerimiento | Qué hacer | Qué se observa |
| :-: | :-- | :-- | :-- |
| 1 | **RF02** Reporte rápido sin cuenta | Sin iniciar sesión, en **Reportar** pulsar «Tomar foto» o «Escoger de la galería» (en escritorio también se puede arrastrar la imagen). Probar además con un video o GIF. | Solo se aceptan JPG/PNG; se muestran las recomendaciones de seguridad y la vista previa con «Cambiar foto». La foto queda en Supabase Storage (bucket `reportes`). |
| 2 | **RF03** Validación con IA | Subir una foto sin animal (paisaje, captura de pantalla). | Diálogo «Foto no válida» con «Cambiar foto» / «Continuar de todos modos». Si se continúa, el reporte queda **por verificar**. |
| 3 | **RF04** Ubicación | Permitir la ubicación al navegador. Luego pulsar «Ajustar en el mapa» y mover el pin. | Etiqueta «Ubicación detectada» con el barrio; en el mapa el sector se actualiza en tiempo real; al confirmar cambia a «Ubicación confirmada en mapa». |
| 4 | **RF05** Gravedad y condición | Intentar enviar sin elegir «¿Cómo se ve?». Luego elegir *Urgente* y marcar *Herido*. | No permite enviar sin gravedad; las condiciones son opcionales y múltiples. |
| 5 | **RF07** Código de seguimiento | Pulsar «Enviar reporte». | Pantalla de confirmación con código de 10 caracteres, «Copiar código», «WhatsApp», «Ver el estado de mi reporte» y «Hacer otro reporte». |
| 6 | **RF06** Posible duplicado | «Hacer otro reporte» en el mismo lugar con una descripción parecida. | Aviso «¿Es este animal?» con distancia, tiempo y descripción; «Sí, es el mismo» une el reporte al caso existente. |
| 7 | **RF08** Consulta por código | En **Seguimiento** ingresar el código (o abrir `http://localhost:8080/seguimiento/CODIGO`). Probar también un código inventado. | Línea de estados *Reportado → En ruta → Rescatado → Cerrado*, última nota y mapa; con un código inexistente, «Código no encontrado». Con un caso abierto, la tarjeta indica «Se actualiza solo cada 20 s». |
| 8 | **RF01** Roles y verificación | En **Cuenta** iniciar sesión como `pendiente@quito.ec` y abrir **Casos**. | El panel muestra «Acceso restringido (403)». |
| 9 | **RF01 / RF03 / RF08** Panel del rescatista | Cerrar sesión e ingresar como `rescatista@quito.ec`. En **Casos** usar el filtro «Por verificar», luego «Activos» → «Actualizar estado» (*En ruta* + nota). | Casos ordenados por prioridad; descarte con motivo «no es un animal»; con la consulta del paso 7 abierta en otra ventana, el nuevo estado y la nota aparecen solos en unos segundos. |
| 10 | **RF01** Verificación por el administrador | Ingresar con la cuenta de `ADMIN_EMAIL` → **Cuenta** → «Verificación de cuentas» (o abrir `http://localhost:8080/admin`). Verificar a `pendiente@quito.ec`. Luego ingresar como ese rescatista. | La cuenta pasa a *Activa* y el panel de rescate se habilita sin volver a iniciar sesión. Un usuario que no es administrador que abra `/admin` es enviado a su cuenta, y el backend responde `403`. |
| 11 | **RF01** Registro con rol | En **Cuenta** → «Regístrate» y elegir *Rescatista*. | Exige teléfono y zona de atención; la cuenta queda pendiente de verificación. |
| 12 | **RF01** Verificación de correo | Registrarse con un correo real e intentar ingresar antes de abrir el correo. | Llega el correo «Confirma tu cuenta» (Brevo). Sin confirmar, el login muestra «Confirma tu correo» y el botón «Reenviar correo de confirmación». Al abrir el enlace, la sesión se inicia sola. |
| 13 | **RF01** Recuperar contraseña | En **Cuenta** → «¿Olvidaste tu contraseña?» con un correo real registrado. Abrir el enlace del correo y elegir una clave nueva. | Mensaje idéntico exista o no el correo; el enlace abre `/restablecer` y sirve una sola vez. |
| 14 | **RF01** Google / Facebook | Con los proveedores habilitados, pulsar «Continuar con Google» o «Facebook». | La primera vez se aplica el rol elegido (un rescatista también debe llenar teléfono y zona); después el rol no cambia. |
| 15 | **RF02** Sesión anónima | Hacer un reporte sin cuenta y luego iniciar sesión como `ciudadano@quito.ec` en el mismo navegador. | El reporte anónimo aparece en «Mis casos» de la cuenta. En Supabase → *Authentication → Users* se ve el usuario *anonymous*. |
| 16 | Peticiones repetidas | Pulsar varias veces seguidas «Enviar reporte», o cambiar de foto muchas veces. | Se crea un solo reporte con un solo código; tras 10 fotos sin reportar en una hora aparece «Subiste muchas fotos…». |
| 17 | **RF08** Reglas del ciclo de vida | Como rescatista, llevar un caso a *Rescatado* y luego a *Cerrado*. | Solo se ofrecen estados posteriores; un caso cerrado ya no muestra acciones (el backend responde `409` si se intenta). |

> En pantallas anchas la navegación está arriba; en un celular o ventana angosta aparece la barra
> inferior (Reportar · Seguimiento · Casos · Cuenta).

---

## 6. Pruebas automatizadas

```bash
# Backend: reglas de dominio, API completa por HU (adaptadores en memoria, Supabase Auth simulado)
# y la consulta PostGIS de duplicados contra Supabase (se omite sin DATABASE_URL; corre dentro de
# una transacción que se revierte, no deja datos)
cd apps/backend
pnpm test

# Aplicación: casos de uso, controlador del reporte y reglas de arquitectura
cd ../flutter_app
flutter analyze
flutter test
```

`test/architecture_test.dart` verifica automáticamente la regla de dependencias de Clean Architecture
(el dominio no depende de Flutter, de la red ni de la capa de presentación).

---

## 7. Opcional: ejecutar en un teléfono Android

1. Activar la *depuración USB* en el teléfono y conectarlo (o abrir un emulador de Android Studio).
2. Si es un **emulador**: `flutter run` (la app usa `http://10.0.2.2:3000` automáticamente).
3. Si es un **teléfono físico** en la misma red Wi-Fi que el computador:

   ```bash
   flutter run --dart-define=API_URL=http://IP-DEL-COMPUTADOR:3000
   ```

   La IP se obtiene con `ipconfig` (Windows) o `ifconfig` (macOS/Linux).

Los enlaces de los correos (confirmación y recuperación) se abren en la app web. El regreso de
Google/Facebook al teléfono usa el esquema `io.huellasuio.app://login-callback/`.

---

## 8. Problemas frecuentes

| Síntoma | Causa | Solución |
| :-- | :-- | :-- |
| «No hay conexión con el servidor» o error *CORS* en la consola del navegador | El backend no está corriendo, o se ejecuta con `NODE_ENV=production` y el origen no está en `CORS_ORIGIN` | Revisar la terminal del paso 4. En desarrollo se acepta cualquier `http://localhost:<puerto>`; en producción, agregar el dominio de la app a `CORS_ORIGIN` y reiniciar el backend. |
| `Authentication failed` o `Can't reach database server` | `DATABASE_URL` incompleta o contraseña incorrecta | Copiar la cadena *Session pooler* del botón **Connect** de Supabase y poner la contraseña (codificada para URL si tiene símbolos). |
| `Falta SUPABASE_URL en el entorno` | No existe `apps/backend/.env` | Repetir el paso 1. |
| No llega el correo de confirmación | SMTP de Brevo sin configurar, remitente no verificado o límite de envíos | Revisar [SUPABASE-CONFIGURACION.md §2.3](./SUPABASE-CONFIGURACION.md) y *Authentication → Logs* en Supabase. Revisar spam. |
| «Confirma tu correo antes de iniciar sesión» | La cuenta no abrió el enlace | Usar «Reenviar correo de confirmación». Las cuentas del seed ya vienen confirmadas. |
| El enlace del correo abre otra dirección | *Site URL* / *Redirect URLs* de Supabase | Agregar `http://localhost:8080/**` en *Authentication → URL Configuration*. |
| Las fotos se guardan en `apps/backend/uploads` | Falta `SUPABASE_SECRET_KEY` | Agregarla al `.env` y reiniciar el backend. |
| La primera foto tarda mucho | Se está descargando el modelo CLIP | Esperar el mensaje «Modelo IA CLIP listo en memoria» o usar `ANIMAL_DETECTOR=mock`. |
| Siempre aparece «Ubicación referencial (Quito)» | El navegador bloqueó la ubicación | Permitir la ubicación en el ícono del candado de la barra de direcciones, o ajustar el punto en el mapa. |
| El puerto 8080 o 3000 está ocupado | Otra aplicación lo usa | Cambiar `--web-port` (y agregar ese origen a `CORS_ORIGIN` y a las *Redirect URLs* de Supabase) o `PORT` en `.env`. |

Para detener todo: `Ctrl + C` en ambas terminales.
