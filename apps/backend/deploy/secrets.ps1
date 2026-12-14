<#
.SYNOPSIS
  Sube DATABASE_URL y SUPABASE_SECRET_KEY a Google Secret Manager sin mostrarlos.

.DESCRIPTION
  Lee los valores de apps/backend/.env (o los pide con entrada oculta si no están),
  los escribe en un archivo temporal SIN salto de línea final, crea el secreto o le
  agrega una versión nueva, y borra el archivo temporal. Ningún valor se imprime.
  Requiere haber hecho `gcloud auth login` y `gcloud config set project <id>`.

.EXAMPLE
  pwsh -File apps/backend/deploy/secrets.ps1
#>
param(
  [string]$EnvFile = (Join-Path $PSScriptRoot "..\.env")
)
$ErrorActionPreference = "Stop"

# Nombre del secreto en Secret Manager  ->  variable del .env
$secrets = [ordered]@{
  "huellas-database-url"        = "DATABASE_URL"
  "huellas-supabase-secret-key" = "SUPABASE_SECRET_KEY"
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

$project = (gcloud config get-value project 2>$null)
if (-not $project) { throw "No hay proyecto activo. Ejecuta: gcloud config set project <id-del-proyecto>" }
Write-Host "Proyecto: $project"
gcloud services enable secretmanager.googleapis.com
if ($LASTEXITCODE -ne 0) { throw "No se pudo habilitar Secret Manager." }

foreach ($secret in $secrets.Keys) {
  $var = $secrets[$secret]
  $value = Read-EnvValue $var
  if (-not $value) {
    $value = Read-Host "Pega el valor de $var (no se mostrará)" -MaskInput
  }
  if (-not $value) { throw "$var está vacío." }

  $tmp = New-TemporaryFile
  try {
    [IO.File]::WriteAllText($tmp.FullName, $value)   # sin salto de línea final
    gcloud secrets describe $secret *> $null
    if ($LASTEXITCODE -eq 0) {
      gcloud secrets versions add $secret --data-file $tmp.FullName *> $null
    } else {
      gcloud secrets create $secret --replication-policy automatic --data-file $tmp.FullName *> $null
    }
    if ($LASTEXITCODE -ne 0) { throw "No se pudo guardar $secret." }
    Write-Host "OK  $secret  <-  $var"
  } finally {
    Remove-Item $tmp.FullName -Force
    $value = $null
  }
}
