# Despliegue de Huellas UIO

| Parte | Plataforma | URL resultante | Costo |
|---|---|---|---|
| Base de datos, Auth y Storage | Supabase (plan Free, AWS us-east-2) | `https://lcmgopunwrtdhuxdwfjk.supabase.co` | $0 |
| Backend (Node + CLIP) | Google Cloud Run (us-east5) | `https://huellas-api-….us-east5.run.app` | $0 con la prueba gratuita de $300 / 90 días |
| PWA | Vercel (Hobby) | `https://<proyecto>.vercel.app` | $0 |
| Correos de Auth | Brevo (SMTP, plan Free) | — | $0 (300 correos/día) |

## Protección de costos

- **Prueba gratuita:** mientras no actives la «cuenta completa», Google no cobra; al acabar el crédito o los 90 días, los servicios se detienen.
- **Cloud Run:** 0 instancias mínimas, 2 máximas, 1 GiB, 1 vCPU, CPU cobrada solo durante las peticiones.
- **Imagen ligera:** CLIP cuantizado (`CLIP_DTYPE=q8`, ~370 MB de RAM con el servidor) y sin binarios de GPU: ~400 MB comprimida, dentro de los 0,5 GB gratis de Artifact Registry, que además conserva solo las 2 últimas imágenes.
- **Sin Cloud Build:** la imagen se construye en tu equipo con Docker Desktop.
- **Presupuesto de $1 con alertas:** solo avisa, no corta el gasto; la protección real son los puntos anteriores.

## Pasos

### 1. Google Cloud (una vez)
1. Entra a <https://console.cloud.google.com>, acepta la **prueba gratuita** y **no** pulses «Activar cuenta completa».
2. Crea un proyecto, por ejemplo `huellas-uio`, y anota su **ID**.
3. *Facturación → Presupuestos y alertas*: presupuesto de **$1** con alertas al 50, 90 y 100 %.
4. Instala la CLI: `winget install Google.CloudSDK`. Cierra y abre la terminal.
5. `gcloud auth login` y `gcloud config set project <ID>`.

### 2. Secretos (una vez, o cuando cambien)
Sube `DATABASE_URL` y `SUPABASE_SECRET_KEY` desde `apps/backend/.env` sin mostrarlos:
```powershell
pwsh -File apps/backend/deploy/secrets.ps1
```

### 3. Backend en Cloud Run
Con Docker Desktop abierto:
```powershell
pwsh -File apps/backend/deploy/cloudrun.ps1 -ProjectId <ID>
```
Al terminar muestra la URL del backend y comprueba `/api/v1/health`.

### 4. PWA en Vercel
1. `npx vercel login`.
2. Compila con la URL del backend:
   ```powershell
   pwsh -File apps/flutter_app/deploy/web.ps1 -ApiUrl https://huellas-api-….run.app
   ```
3. Primera publicación (interactiva). Desde `apps/flutter_app`, ejecuta `npx vercel deploy build/web --prod`. Responde «no» a enlazar un proyecto existente, ponle de nombre `huellas-uio` y acepta los demás valores por defecto.
4. A partir de aquí, cada nueva versión se publica con el script anterior más `-Deploy`.

### 5. Permitir la PWA en el backend (CORS)
Vuelve a desplegar con la URL de Vercel:
```powershell
pwsh -File apps/backend/deploy/cloudrun.ps1 -ProjectId <ID> -CorsOrigin https://huellas-uio.vercel.app
```

### 6. Supabase
1. *Authentication → URL Configuration*:
   - *Site URL*: `https://huellas-uio.vercel.app`.
   - *Redirect URLs*: agrega `https://huellas-uio.vercel.app/**`.
2. *Authentication → Emails → SMTP Settings* (Brevo):
   - Host `smtp-relay.brevo.com`, puerto `587`.
   - Usuario: el **login SMTP** de Brevo (*SMTP & API*). Contraseña: una **SMTP key** nueva.
   - Remitente: un correo verificado en Brevo (*Senders*). Sin dominio propio, los correos pueden llegar a spam: compruébalo con un registro de prueba.
3. Borra los datos de prueba y cambia la contraseña del ADMIN.

### 7. Login social
- **Google** (*APIs y servicios → Credenciales → tu cliente OAuth*): agrega `https://huellas-uio.vercel.app` en *Orígenes de JavaScript autorizados*. La URI de redirección sigue siendo la de Supabase (`…supabase.co/auth/v1/callback`).
- **Facebook** (Meta for Developers): agrega el dominio de Vercel y una URL de política de privacidad, y pasa la app a modo **Live**.

### 8. Mantenimiento
- **UptimeRobot** (gratis): un monitor HTTP cada 5 min a `https://huellas-api-….run.app/api/v1/health`. Mantiene caliente el backend y con actividad a Supabase (el plan Free se pausa tras 7 días sin uso).
- **Logs:** `gcloud run services logs read huellas-api --region us-east5`.
- **Antes de que acaben los 90 días:** decide si activas la cuenta completa (los límites de arriba te mantienen en la capa gratuita) o mueves el backend a otro proveedor.

## Probar la imagen en local
```powershell
docker build -f apps/backend/Dockerfile -t huellas-api:local .
docker run --rm -p 8081:8080 -e DATABASE_URL=… -e SUPABASE_URL=… -e SUPABASE_SECRET_KEY=… huellas-api:local
```
`--env-file` de Docker no quita las comillas del `.env`: pasa los valores sin comillas.
