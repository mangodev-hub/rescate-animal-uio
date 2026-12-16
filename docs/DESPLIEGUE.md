# Despliegue de Huellas UIO

| Parte | Plataforma | URL resultante | Costo |
|---|---|---|---|
| Base de datos, Auth y Storage | Supabase (plan Free, AWS us-east-2) | `https://lcmgopunwrtdhuxdwfjk.supabase.co` | $0 |
| Backend (Node + CLIP) | Azure Container Apps (northcentralus) | `https://huellas-api.victorioussand-2af908d9.northcentralus.azurecontainerapps.io` | $0: ~5 USD/mes salen del crédito de Azure for Students |
| PWA | Vercel (Hobby) | `https://huellas-uio-eta.vercel.app` | $0 |
| Correos de Auth | Brevo (SMTP, plan Free) | — | $0 (300 correos/día) |

## Protección de costos

- **Azure for Students:** no pide tarjeta. Da 100 USD de crédito por 12 meses; al agotarse el crédito o el plazo, los servicios se detienen y **no hay cobro**, salvo que tú cambies a pago por uso. Se renueva cada año mientras sigas siendo estudiante.
- **Container Apps:** escala a cero (0 réplicas sin tráfico, 2 como máximo), 0,5 vCPU y 1 GiB. Con el uso de una tesis queda dentro de la concesión gratuita mensual.
- **Container Registry Basic:** es el único gasto fijo, ~5 USD/mes del crédito. El script conserva solo las 2 imágenes más recientes.
- **Imagen ligera:** CLIP cuantizado (`CLIP_DTYPE=q8`, ~370 MB de RAM con el servidor) y sin binarios de GPU: ~400 MB comprimida.
- **Sin Log Analytics ni compilación en la nube:** la imagen se construye en tu equipo con Docker Desktop y los registros se ven en vivo.
- **Crédito restante:** en el portal, busca «Education» → *Overview*.

## Pasos

### 1. Azure (una vez)
1. Activa **Azure for Students** en <https://azure.microsoft.com/free/students> con tu correo institucional (`@epn.edu.ec`). No pide tarjeta.
2. Instala la CLI: `winget install -e --id Microsoft.AzureCLI`. Cierra y abre la terminal.
3. `az login` y elige la suscripción *Azure for Students* si te lo pregunta.

### 2. Backend en Container Apps
Con Docker Desktop abierto:
```powershell
pwsh -File apps/backend/deploy/azure.ps1
```
- La primera vez crea el grupo `huellas-rg`, el registro de imágenes, el entorno y la app (10–15 min). Lee `DATABASE_URL` y `SUPABASE_SECRET_KEY` de `apps/backend/.env` sin mostrarlos y los guarda como secretos de la app.
- Al terminar muestra la URL del backend y comprueba `/api/v1/health`.
- Si cambian esos valores en el `.env`, vuelve a desplegar con `-UpdateSecrets`.
- **Región no permitida:** las suscripciones de estudiante solo admiten algunas regiones. Si falla con `RequestDisallowedByAzure`, mira cuáles tienes con
  `az policy assignment list --disable-scope-strict-match --query "[].parameters.listOfAllowedLocations.value" -o tsv`
  y repite con `-Location <región>` (por ejemplo `canadacentral` o `westus2`).

### 3. PWA en Vercel
1. `npx vercel login`.
2. Compila con la URL del backend:
   ```powershell
   pwsh -File apps/flutter_app/deploy/web.ps1 -ApiUrl https://huellas-api.….azurecontainerapps.io
   ```
3. Primera publicación. Desde `apps/flutter_app/build/web`:
   ```powershell
   npx vercel link --yes --project huellas-uio
   npx vercel git disconnect --confirm-name huellas-uio
   Remove-Item .env.local, .gitignore -ErrorAction SilentlyContinue
   npx vercel deploy --prod --yes
   ```
   - `vercel link` conecta solo el repositorio de GitHub: hay que **desconectarlo**, o cada `git push` intentaría desplegar el repositorio entero y podría reemplazar la PWA.
   - También deja un `.env.local` con un token en la carpeta a publicar: bórralo antes de desplegar.
   - Si el nombre ya existe, Vercel agrega un sufijo: la URL real sale al final del despliegue (aquí, `https://huellas-uio-eta.vercel.app`).
4. A partir de aquí, cada nueva versión se publica con el script anterior más `-Deploy`.

### 4. Permitir la PWA en el backend (CORS)
Vuelve a desplegar con la URL de Vercel (se recuerda en los despliegues siguientes):
```powershell
pwsh -File apps/backend/deploy/azure.ps1 -CorsOrigin https://huellas-uio-eta.vercel.app
```

### 5. Supabase
1. *Authentication → URL Configuration*:
   - *Site URL*: `https://huellas-uio-eta.vercel.app`.
   - *Redirect URLs*: agrega `https://huellas-uio-eta.vercel.app/**`.
2. *Authentication → Emails → SMTP Settings* (Brevo):
   - Host `smtp-relay.brevo.com`, puerto `587`.
   - Usuario: el **login SMTP** de Brevo (*SMTP & API*). Contraseña: una **SMTP key** nueva.
   - Remitente: un correo verificado en Brevo (*Senders*). Sin dominio propio, los correos pueden llegar a spam: compruébalo con un registro de prueba.
3. Borra los datos de prueba y cambia la contraseña del ADMIN.

### 6. Login social
- **Google** (*APIs y servicios → Credenciales → tu cliente OAuth*): agrega `https://huellas-uio-eta.vercel.app` en *Orígenes de JavaScript autorizados*. La URI de redirección sigue siendo la de Supabase (`…supabase.co/auth/v1/callback`).
- **Facebook** (Meta for Developers): agrega el dominio de Vercel y una URL de política de privacidad, y pasa la app a modo **Live**.

### 7. Mantenimiento
- **Supabase activo:** el plan Free se pausa tras 7 días sin uso. En **cron-job.org** (gratis) crea una tarea **diaria** a `https://huellas-api.….azurecontainerapps.io/api/v1/reports/track/PINGHUELLA`: responde 404, pero consulta la base de datos. No uses un ping cada 5 min: mantendría una réplica encendida y gastaría ~10 USD/mes de crédito.
- **Arranque en frío:** tras ~5 min sin tráfico la app se apaga; la primera petición después tarda unos 20–40 s (la PWA espera hasta 45 s). Para la defensa, despliega el día antes con `-AlwaysOn` y después vuelve a desplegar sin esa opción.
- **Logs:** `az containerapp logs show --name huellas-api --resource-group huellas-rg --follow`.
- **Borrar todo en Azure:** `az group delete --name huellas-rg --yes`.

## Probar la imagen en local
```powershell
docker build -f apps/backend/Dockerfile -t huellas-api:local .
docker run --rm -p 8081:8080 -e DATABASE_URL=… -e SUPABASE_URL=… -e SUPABASE_SECRET_KEY=… huellas-api:local
```
`--env-file` de Docker no quita las comillas del `.env`: pasa los valores sin comillas.
