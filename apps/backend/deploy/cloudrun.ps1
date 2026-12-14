<#
.SYNOPSIS
  Construye la imagen del backend, la sube a Artifact Registry y la despliega en Cloud Run.

.DESCRIPTION
  La imagen se construye en tu equipo con Docker Desktop (no usa Cloud Build), así que
  en Google Cloud solo se usan Cloud Run, Artifact Registry y Secret Manager.
  Límites para no salir de la capa gratuita:
    - 0 instancias mínimas (escala a cero) y 2 máximas.
    - 1 GiB de RAM y 1 vCPU, CPU cobrada solo mientras atiende peticiones.
    - Artifact Registry conserva solo las 2 imágenes más recientes.
  Antes, sube los secretos con deploy/secrets.ps1.

.EXAMPLE
  pwsh -File apps/backend/deploy/cloudrun.ps1 -ProjectId huellas-uio
  pwsh -File apps/backend/deploy/cloudrun.ps1 -ProjectId huellas-uio -CorsOrigin https://huellas-uio.vercel.app
#>
param(
  [Parameter(Mandatory)] [string]$ProjectId,
  # Cerca de Supabase (AWS us-east-2, Ohio) y con precio de nivel 1.
  [string]$Region = "us-east5",
  # URL de la app web (Vercel). Varias separadas por coma.
  [string]$CorsOrigin = "",
  [string]$SupabaseUrl = "https://lcmgopunwrtdhuxdwfjk.supabase.co",
  [string]$Service = "huellas-api"
)
$ErrorActionPreference = "Stop"

function Invoke-Gcloud {
  & gcloud @args
  if ($LASTEXITCODE -ne 0) { throw "Falló: gcloud $($args -join ' ')" }
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
$registry = "$Region-docker.pkg.dev"
$image = "$registry/$ProjectId/huellas/api:$(Get-Date -Format 'yyyyMMdd-HHmmss')"
$secrets = "huellas-database-url", "huellas-supabase-secret-key"

Write-Host "`n== 1/5 Proyecto y servicios ==" -ForegroundColor Cyan
Invoke-Gcloud config set project $ProjectId
Invoke-Gcloud services enable run.googleapis.com artifactregistry.googleapis.com secretmanager.googleapis.com

Write-Host "`n== 2/5 Repositorio de imágenes (con limpieza automática) ==" -ForegroundColor Cyan
gcloud artifacts repositories describe huellas --location $Region *> $null
if ($LASTEXITCODE -ne 0) {
  Invoke-Gcloud artifacts repositories create huellas --repository-format docker --location $Region `
    --description "Backend Huellas UIO"
}
Invoke-Gcloud artifacts repositories set-cleanup-policies huellas --location $Region `
  --policy (Join-Path $PSScriptRoot "cleanup-policy.json") --no-dry-run

Write-Host "`n== 3/5 Secretos ==" -ForegroundColor Cyan
foreach ($s in $secrets) {
  gcloud secrets describe $s *> $null
  if ($LASTEXITCODE -ne 0) { throw "Falta el secreto $s. Ejecuta antes: pwsh -File apps/backend/deploy/secrets.ps1" }
}
# La cuenta de servicio con la que corre Cloud Run necesita leerlos.
$projectNumber = gcloud projects describe $ProjectId --format "value(projectNumber)"
$runAccount = "serviceAccount:$projectNumber-compute@developer.gserviceaccount.com"
foreach ($s in $secrets) {
  Invoke-Gcloud secrets add-iam-policy-binding $s --member $runAccount `
    --role roles/secretmanager.secretAccessor --quiet --format none
}

Write-Host "`n== 4/5 Imagen (Docker local -> Artifact Registry) ==" -ForegroundColor Cyan
Invoke-Gcloud auth configure-docker $registry --quiet
docker build --platform linux/amd64 -f "$repoRoot/apps/backend/Dockerfile" -t $image $repoRoot
if ($LASTEXITCODE -ne 0) { throw "Falló docker build (¿está abierto Docker Desktop?)." }
docker push $image
if ($LASTEXITCODE -ne 0) { throw "Falló docker push." }

Write-Host "`n== 5/5 Cloud Run ==" -ForegroundColor Cyan
# «^;^» cambia el separador de gcloud para permitir comas dentro de CORS_ORIGIN.
$envVars = "^;^SUPABASE_URL=$SupabaseUrl;SUPABASE_STORAGE_BUCKET=reportes"
if ($CorsOrigin) { $envVars += ";CORS_ORIGIN=$CorsOrigin" }
else { Write-Warning "Sin -CorsOrigin: la app web no podrá llamar a la API hasta volver a desplegar con su URL." }

Invoke-Gcloud run deploy $Service `
  --image $image `
  --region $Region `
  --allow-unauthenticated `
  --memory 1Gi --cpu 1 `
  --cpu-throttling `
  --min-instances 0 --max-instances 2 `
  --concurrency 20 --timeout 60 `
  --set-env-vars $envVars `
  --set-secrets "DATABASE_URL=huellas-database-url:latest,SUPABASE_SECRET_KEY=huellas-supabase-secret-key:latest"

$url = gcloud run services describe $Service --region $Region --format "value(status.url)"
Write-Host "`nBackend desplegado: $url" -ForegroundColor Green
try {
  $health = Invoke-RestMethod "$url/api/v1/health" -TimeoutSec 90
  Write-Host "Salud: $($health | ConvertTo-Json -Compress)"
} catch {
  Write-Warning "La API aún no responde ($($_.Exception.Message)). Revisa: gcloud run services logs read $Service --region $Region"
}
Write-Host "Usa esta URL como -ApiUrl al construir la app web: $url"
