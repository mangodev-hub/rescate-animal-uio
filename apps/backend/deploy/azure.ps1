<#
.SYNOPSIS
  Construye la imagen del backend, la sube a Azure Container Registry y la despliega en
  Azure Container Apps.

.DESCRIPTION
  Pensado para una suscripción «Azure for Students» (crédito sin tarjeta: al agotarse,
  los servicios se detienen y no hay cobro). La imagen se construye en tu equipo con
  Docker Desktop.
  Gasto previsto:
    - Container Apps escala a cero (0 réplicas sin tráfico, 2 como máximo) con 0,5 vCPU y
      1 GiB: con poco uso queda dentro de la concesión gratuita mensual.
    - Container Registry Basic: ~5 USD/mes del crédito. Solo se conservan las 2 imágenes
      más recientes.
    - Sin Log Analytics: los registros se ven en vivo con `az containerapp logs show`.
  La primera vez (o con -UpdateSecrets) lee DATABASE_URL y SUPABASE_SECRET_KEY de
  apps/backend/.env (o los pide con entrada oculta) y los guarda como secretos de la app.
  Ningún valor se imprime.

.EXAMPLE
  pwsh -File apps/backend/deploy/azure.ps1
  pwsh -File apps/backend/deploy/azure.ps1 -CorsOrigin https://huellas-uio.vercel.app
  pwsh -File apps/backend/deploy/azure.ps1 -AlwaysOn   # 1 réplica siempre encendida
#>
param(
  # Región permitida por Azure for Students (canadacentral, westus2, chilecentral, spaincentral,
  # northcentralus); Chicago es la más cercana a Supabase (AWS us-east-2, Ohio).
  [string]$Location = "northcentralus",
  [string]$ResourceGroup = "huellas-rg",
  [string]$App = "huellas-api",
  [string]$Environment = "huellas-env",
  # URL de la app web (Vercel). Varias separadas por coma. Si se omite, se conserva la anterior.
  [string]$CorsOrigin = "",
  [string]$SupabaseUrl = "https://lcmgopunwrtdhuxdwfjk.supabase.co",
  # Vuelve a subir DATABASE_URL y SUPABASE_SECRET_KEY (si cambiaron en el .env).
  [switch]$UpdateSecrets,
  # Mantiene 1 réplica encendida (sin arranque en frío). Gasta crédito todo el tiempo:
  # úsalo solo para la defensa y vuelve a desplegar sin él después.
  [switch]$AlwaysOn,
  [string]$EnvFile = (Join-Path $PSScriptRoot "..\.env")
)
$ErrorActionPreference = "Stop"

# Solo se muestra el comando (az <grupo> <acción>), nunca sus argumentos: pueden llevar claves.
function Invoke-Az {
  $out = & az @args
  if ($LASTEXITCODE -ne 0) { throw "Falló: az $($args[0..1] -join ' ') (mira el error de arriba)" }
  $out
}

function Read-EnvValue([string]$name) {
  if (-not (Test-Path $EnvFile)) { return $null }
  foreach ($line in Get-Content $EnvFile -Encoding utf8) {
    if ($line -match "^\s*$name\s*=\s*(.*?)\s*$") {
      $value = $Matches[1]
      if ($value.Length -ge 2 -and $value[0] -eq $value[-1] -and "'`"".Contains($value[0])) {
        $value = $value.Substring(1, $value.Length - 2)
      }
      return $value
    }
  }
  return $null
}

foreach ($cmd in "az", "docker") {
  if (-not (Get-Command $cmd -ErrorAction SilentlyContinue)) {
    throw "No se encontró '$cmd'. Revisa los requisitos en docs/DESPLIEGUE.md."
  }
}

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..\..")).Path
# Nombre del secreto en Container Apps  ->  variable del .env
$secrets = [ordered]@{
  "database-url"        = "DATABASE_URL"
  "supabase-secret-key" = "SUPABASE_SECRET_KEY"
}

Write-Host "`n== 1/6 Cuenta ==" -ForegroundColor Cyan
$account = az account show --output json 2>$null | ConvertFrom-Json
if (-not $account) { throw "No has iniciado sesión. Ejecuta: az login" }
Write-Host "Suscripción: $($account.name)"
if ($account.name -notmatch "Student|Estudiante") {
  Write-Warning "La suscripción activa no parece ser «Azure for Students». Si tiene tarjeta, podría generar cobros."
}
Invoke-Az extension add --name containerapp --upgrade --yes --only-show-errors
foreach ($ns in "Microsoft.App", "Microsoft.ContainerRegistry") {
  if ((az provider show --namespace $ns --query registrationState --output tsv) -ne "Registered") {
    Write-Host "Registrando $ns (tarda unos minutos la primera vez)..."
    Invoke-Az provider register --namespace $ns --wait
  }
}

Write-Host "`n== 2/6 Grupo de recursos y registro de imágenes ==" -ForegroundColor Cyan
Invoke-Az group create --name $ResourceGroup --location $Location --output none
# El nombre del registro es global en Azure: se deriva de tu suscripción para que sea único.
$acr = "huellas" + ($account.id -replace "-", "").Substring(0, 8)
az acr show --name $acr --resource-group $ResourceGroup --output none *> $null
if ($LASTEXITCODE -ne 0) {
  Invoke-Az acr create --name $acr --resource-group $ResourceGroup --location $Location `
    --sku Basic --admin-enabled true --output none
} else {
  Invoke-Az acr update --name $acr --admin-enabled true --output none
}
$acrServer = Invoke-Az acr show --name $acr --query loginServer --output tsv

Write-Host "`n== 3/6 Imagen (Docker local -> $acrServer) ==" -ForegroundColor Cyan
$image = "$acrServer/${App}:$(Get-Date -Format 'yyyyMMdd-HHmmss')"
Invoke-Az acr login --name $acr --only-show-errors
# Certificados raíz de confianza de Windows para la construcción: si un antivirus (Kaspersky,
# ESET…) o un proxy analiza HTTPS, las descargas de npm y Hugging Face fallarían sin ellos.
# Viajan como secreto de BuildKit: no quedan en la imagen. Son certificados públicos.
$caFile = Join-Path ([IO.Path]::GetTempPath()) "huellas-ca-$([guid]::NewGuid()).pem"
$pem = Get-ChildItem Cert:\LocalMachine\Root, Cert:\CurrentUser\Root |
  Sort-Object Thumbprint -Unique |
  ForEach-Object {
    "-----BEGIN CERTIFICATE-----`n" +
    ([Convert]::ToBase64String($_.RawData, "InsertLineBreaks") -replace "`r", "") +
    "`n-----END CERTIFICATE-----`n"
  }
[IO.File]::WriteAllText($caFile, ($pem -join ""))
try {
  docker build --platform linux/amd64 --secret "id=extra_ca,src=$caFile" `
    -f "$repoRoot/apps/backend/Dockerfile" -t $image $repoRoot
  if ($LASTEXITCODE -ne 0) { throw "Falló docker build (¿está abierto Docker Desktop?)." }
} finally {
  Remove-Item $caFile -Force
}
docker push $image
if ($LASTEXITCODE -ne 0) { throw "Falló docker push." }

Write-Host "`n== 4/6 Entorno de Container Apps ==" -ForegroundColor Cyan
az containerapp env show --name $Environment --resource-group $ResourceGroup --output none *> $null
if ($LASTEXITCODE -ne 0) {
  Invoke-Az containerapp env create --name $Environment --resource-group $ResourceGroup `
    --location $Location --logs-destination none --output none
}

Write-Host "`n== 5/6 Aplicación ==" -ForegroundColor Cyan
az containerapp show --name $App --resource-group $ResourceGroup --output none *> $null
$exists = $LASTEXITCODE -eq 0

$envVars = @(
  "SUPABASE_URL=$SupabaseUrl",
  "SUPABASE_STORAGE_BUCKET=reportes",
  "DATABASE_URL=secretref:database-url",
  "SUPABASE_SECRET_KEY=secretref:supabase-secret-key"
)
if ($CorsOrigin) { $envVars += "CORS_ORIGIN=$CorsOrigin" }
elseif (-not $exists) { Write-Warning "Sin -CorsOrigin: la app web no podrá llamar a la API hasta volver a desplegar con su URL." }
$minReplicas = if ($AlwaysOn) { 1 } else { 0 }
$scale = @("--cpu", "0.5", "--memory", "1.0Gi", "--min-replicas", "$minReplicas", "--max-replicas", "2")

# Los secretos viajan en archivos temporales («@archivo» los lee la CLI): así no pasan por
# cmd.exe, que rompería caracteres como & o % de DATABASE_URL, ni quedan en la línea de comandos.
$tmpDir = Join-Path ([IO.Path]::GetTempPath()) "huellas-$([guid]::NewGuid())"
New-Item -ItemType Directory $tmpDir | Out-Null
try {
  $secretArgs = @()
  if (-not $exists -or $UpdateSecrets) {
    foreach ($name in $secrets.Keys) {
      $var = $secrets[$name]
      $value = Read-EnvValue $var
      if (-not $value) { $value = Read-Host "Pega el valor de $var (no se mostrará)" -MaskInput }
      if (-not $value) { throw "$var está vacío." }
      $file = Join-Path $tmpDir $name
      [IO.File]::WriteAllText($file, "$name=$value")   # sin salto de línea final
      $secretArgs += "@$file"
      $value = $null
      Write-Host "Secreto listo: $name  <-  $var"
    }
  }

  if (-not $exists) {
    $acrUser = Invoke-Az acr credential show --name $acr --query username --output tsv
    $acrPass = Invoke-Az acr credential show --name $acr --query "passwords[0].value" --output tsv
    Invoke-Az containerapp create --name $App --resource-group $ResourceGroup `
      --environment $Environment --image $image `
      --registry-server $acrServer --registry-username $acrUser --registry-password $acrPass `
      --ingress external --target-port 8080 @scale `
      --secrets @secretArgs --env-vars @envVars --output none
    $acrPass = $null
  } else {
    if ($UpdateSecrets) {
      Invoke-Az containerapp secret set --name $App --resource-group $ResourceGroup `
        --secrets @secretArgs --output none
    }
    # Una imagen nueva crea una revisión nueva, que ya lee los secretos actualizados.
    Invoke-Az containerapp update --name $App --resource-group $ResourceGroup `
      --image $image @scale --set-env-vars @envVars --output none
  }
} finally {
  Remove-Item $tmpDir -Recurse -Force
}

Write-Host "`n== 6/6 Limpieza de imágenes antiguas (se conservan 2) ==" -ForegroundColor Cyan
$tags = Invoke-Az acr repository show-tags --name $acr --repository $App --orderby time_desc --output tsv
foreach ($tag in @($tags) | Select-Object -Skip 2) {
  Invoke-Az acr repository delete --name $acr --image "${App}:$tag" --yes --output none
  Write-Host "Borrada ${App}:$tag"
}

$fqdn = Invoke-Az containerapp show --name $App --resource-group $ResourceGroup `
  --query properties.configuration.ingress.fqdn --output tsv
$url = "https://$fqdn"
Write-Host "`nBackend desplegado: $url" -ForegroundColor Green
Write-Host "Comprobando /api/v1/health (el primer arranque puede tardar hasta 2 min)..."
try {
  $health = Invoke-RestMethod "$url/api/v1/health" -TimeoutSec 180
  Write-Host "Salud: $($health | ConvertTo-Json -Compress)"
} catch {
  Write-Warning "La API aún no responde ($($_.Exception.Message)). Revisa: az containerapp logs show --name $App --resource-group $ResourceGroup --follow"
}
Write-Host "Usa esta URL como -ApiUrl al construir la app web: $url"
