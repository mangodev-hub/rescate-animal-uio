<#
.SYNOPSIS
  Construye la PWA de producción y (opcional) la publica en Vercel.

.DESCRIPTION
  - Compila con la URL del backend en Azure Container Apps (API_URL).
  - NUNCA incluye DEMO_PASSWORD: todo --dart-define queda legible en el JavaScript público.
  - Copia deploy/vercel.json a build/web (todas las rutas -> index.html para que abran
    los enlaces directos como /seguimiento/<código>, y sin caché en los archivos de arranque).
  - Conserva el enlace con el proyecto de Vercel (.vercel) entre compilaciones.

.EXAMPLE
  pwsh -File apps/flutter_app/deploy/web.ps1 -ApiUrl https://huellas-api.xxxx.northcentralus.azurecontainerapps.io
  pwsh -File apps/flutter_app/deploy/web.ps1 -ApiUrl https://huellas-api.xxxx.northcentralus.azurecontainerapps.io -Deploy
#>
param(
  [Parameter(Mandatory)] [string]$ApiUrl,
  # Opcional: por defecto la app usa su propio origen (https://<proyecto>.vercel.app).
  [string]$PublicAppUrl = "",
  # Publica en Vercel tras compilar (la primera vez hazlo a mano: ver docs/DESPLIEGUE.md).
  [switch]$Deploy
)
$ErrorActionPreference = "Stop"

if ($ApiUrl -notmatch '^https://') { throw "ApiUrl debe empezar con https:// (la PWA en producción exige HTTPS)." }

$app = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$out = Join-Path $app "build\web"
$link = Join-Path $out ".vercel"
$linkBackup = Join-Path $app ".vercel-link"

Push-Location $app
try {
  if (Test-Path $link) { Move-Item $link $linkBackup -Force }

  $defines = @("--dart-define=API_URL=$($ApiUrl.TrimEnd('/'))")
  if ($PublicAppUrl) { $defines += "--dart-define=PUBLIC_APP_URL=$($PublicAppUrl.TrimEnd('/'))" }

  flutter build web --release @defines
  if ($LASTEXITCODE -ne 0) { throw "Falló flutter build web." }

  Copy-Item (Join-Path $PSScriptRoot "vercel.json") (Join-Path $out "vercel.json") -Force
  if (Test-Path $linkBackup) { Move-Item $linkBackup $link -Force }

  Write-Host "`nBuild listo en $out" -ForegroundColor Green

  if ($Deploy) {
    if (-not (Test-Path $link)) {
      throw "Este build aún no está enlazado a Vercel. La primera vez ejecuta: npx vercel deploy build/web --prod (desde apps/flutter_app)."
    }
    npx vercel deploy $out --prod
    if ($LASTEXITCODE -ne 0) { throw "Falló vercel deploy." }
  }
} finally {
  if (Test-Path $linkBackup) { Move-Item $linkBackup $link -Force -ErrorAction SilentlyContinue }
  Pop-Location
}
