<#
.SYNOPSIS
  Bootstraps Jellyserve directories, .env defaults, and validates Docker Compose on Windows.
#>
$ErrorActionPreference = "Stop"
$RootDir = Split-Path -Parent $PSScriptRoot
Set-Location $RootDir

$envFile = Join-Path $RootDir ".env"
if (-not (Test-Path -LiteralPath $envFile)) {
  Copy-Item -LiteralPath (Join-Path $RootDir ".env.example") -Destination $envFile
  Write-Host "[setup] Created .env from .env.example" -ForegroundColor Green
}

$envRaw = Get-Content -LiteralPath $envFile -Raw
if ($envRaw -match '(?m)^ARR_WEBHOOK_SECRET=\s*$') {
  $bytes = New-Object byte[] 24
  [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
  $secret = ($bytes | ForEach-Object { $_.ToString("x2") }) -join ""
  $envRaw = [regex]::Replace($envRaw, '(?m)^ARR_WEBHOOK_SECRET=\s*$', "ARR_WEBHOOK_SECRET=$secret")
  [System.IO.File]::WriteAllText($envFile, $envRaw, [System.Text.UTF8Encoding]::new($false))
  Write-Host "[setup] Generated random ARR_WEBHOOK_SECRET in .env" -ForegroundColor Green
}

function Get-EnvVal([string]$key, [string]$defaultVal) {
  $m = [regex]::Match($envRaw, "(?m)^\s*$key=([^\r\n]*)")
  if ($m.Success -and $m.Groups[1].Value.Trim()) { return $m.Groups[1].Value.Trim() }
  return $defaultVal
}

$cfgRoot = Get-EnvVal "CONFIG_ROOT" "./config"
$medRoot = Get-EnvVal "MEDIA_ROOT" "./media"
$stgRoot = Get-EnvVal "STAGING_ROOT" "./staging"

$dirs = @(
  "$cfgRoot/jellyfin", "$cfgRoot/seerr", "$cfgRoot/sonarr", "$cfgRoot/radarr",
  "$cfgRoot/prowlarr", "$cfgRoot/sabnzbd", "$cfgRoot/tracearr", "$cfgRoot/tugtainer",
  "$medRoot/Downloads/usenet/incomplete",
  "$medRoot/Downloads/usenet/complete/movies",
  "$medRoot/Downloads/usenet/complete/tv",
  "$medRoot/Downloads/torrents",
  "$medRoot/Movies", "$medRoot/TV", "$medRoot/Music",
  $stgRoot
)

Write-Host "[setup] Creating directory structure..." -ForegroundColor Cyan
foreach ($d in $dirs) {
  New-Item -ItemType Directory -Path $d -Force | Out-Null
}

Write-Host "[setup] Validating docker-compose.yml..." -ForegroundColor Cyan
docker compose config --quiet
if ($LASTEXITCODE -ne 0) { throw "docker compose config validation failed." }

Write-Host "[setup] Ready! Review .env (use forward slashes for Windows paths), then run: docker compose up -d" -ForegroundColor Green
