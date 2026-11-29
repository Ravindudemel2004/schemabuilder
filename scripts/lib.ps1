# ============================================================================
# Shared helpers for MongoDB Schema Builder management scripts (Windows PowerShell).
# Dot-sourced by install.ps1, start.ps1, stop.ps1, restart.ps1, logs.ps1,
# status.ps1 and update.ps1 — do not execute this file directly.
# Requires Windows PowerShell 5.1 or newer.
# ============================================================================

# Project root = parent of the scripts directory containing this file.
$ProjectRoot = Split-Path -Parent $PSScriptRoot

function Write-Info  { param($m) Write-Host "[INFO] $m" -ForegroundColor Cyan }
function Write-Ok    { param($m) Write-Host "[OK] $m" -ForegroundColor Green }
function Write-Warn  { param($m) Write-Host "[WARN] $m" -ForegroundColor Yellow }
function Write-Err   { param($m) Write-Host "[ERROR] $m" -ForegroundColor Red }
function Write-Section { param($m) Write-Host "`n==> $m" -ForegroundColor Cyan }

function Test-DockerCli {
  return [bool](Get-Command docker -ErrorAction SilentlyContinue)
}

function Test-DockerDaemon {
  try {
    & docker info *> $null
    return ($LASTEXITCODE -eq 0)
  } catch {
    return $false
  }
}

function Test-ComposeV2 {
  try {
    & docker compose version *> $null
    return ($LASTEXITCODE -eq 0)
  } catch {
    return $false
  }
}

function Test-ComposeV1 {
  return [bool](Get-Command docker-compose -ErrorAction SilentlyContinue)
}

# Run a Docker Compose command through v2 (preferred) or v1 (fallback).
# Throws when the command fails; callers that expect an empty result should
# wrap it in try/catch. Uses $args so flags like -q pass through unchanged.
function Invoke-Compose {
  $ComposeArgs = $args

  if (Test-ComposeV2) {
    & docker compose @ComposeArgs
  } elseif (Test-ComposeV1) {
    & docker-compose @ComposeArgs
  } else {
    throw "Docker Compose is not available. See https://docs.docker.com/compose/install/"
  }

  if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose command failed: $($ComposeArgs -join ' ') (exit code $LASTEXITCODE)"
  }
}

function Require-Docker {
  if (-not (Test-DockerCli)) {
    Write-Err "Docker is not installed or not on PATH."
    Write-Host "  Install Docker Desktop: https://www.docker.com/products/docker-desktop"
    exit 1
  }
  if (-not (Test-DockerDaemon)) {
    Write-Err "Docker daemon is not running."
    Write-Host "  Start Docker Desktop and re-run this script."
    exit 1
  }
}

function Require-Compose {
  if (Test-ComposeV2) {
    return
  }
  if (Test-ComposeV1) {
    Write-Warn "Using legacy docker-compose (v1). Consider upgrading to the Compose plugin."
    return
  }
  Write-Err "Docker Compose is not installed. See https://docs.docker.com/compose/install/"
  exit 1
}

# Create .env from .env.example only when .env is absent (never overwrite).
function Ensure-EnvFile {
  if (Test-Path ".env") {
    return
  }
  if (Test-Path ".env.example") {
    Copy-Item ".env.example" ".env"
    Write-Ok "Created .env from .env.example (an existing .env is never overwritten)."
  } else {
    @(
      "APP_PORT=8080",
      "IMAGE_TAG=local",
      "COMPOSE_PROJECT_NAME=schema-builder"
    ) | Set-Content -FilePath ".env" -Encoding Ascii
    Write-Warn ".env.example was missing - created .env with default values."
  }
}

# Read KEY from .env, falling back to a default.
function Env-Get {
  param(
    [Parameter(Mandatory = $true)][string]$Key,
    [string]$Default = ''
  )

  $value = ''
  if (Test-Path ".env") {
    $line = Get-Content ".env" |
      Where-Object { $_ -match "^\s*$([regex]::Escape($Key))\s*=" } |
      Select-Object -Last 1
    if ($line) {
      $value = ($line -split '=', 2)[1]
      if ($null -eq $value) { $value = '' }
      $value = $value.Trim().Trim('"').Trim("'")
    }
  }

  if ($value -ne '') { return $value }
  return $Default
}

function App-Port {
  $raw = Env-Get 'APP_PORT' '8080'
  $parsed = 0
  if (-not [int]::TryParse($raw, [ref]$parsed) -or $parsed -lt 1 -or $parsed -gt 65535) {
    Write-Err "Invalid APP_PORT '$raw' in .env - it must be a number between 1 and 65535."
    exit 1
  }
  return $parsed
}

function Published-Port {
  try {
    $mapped = Invoke-Compose port app 80 2>$null | Select-Object -First 1
    if ($mapped) {
      $hostPort = ("$mapped".Trim()) -replace '.*:', ''
      $parsed = 0
      if ([int]::TryParse($hostPort, [ref]$parsed)) { return $parsed }
    }
  } catch { }
  return (App-Port)
}

function Container-Id {
  try {
    $id = Invoke-Compose ps -q app 2>$null | Select-Object -First 1
    if ($id) { return "$id".Trim() }
  } catch { }
  return $null
}

function Container-Health {
  $cid = Container-Id
  if (-not $cid) { return $null }
  try {
    $health = & docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$cid" 2>$null
    return "$health".Trim()
  } catch {
    return $null
  }
}

function Http-Ok {
  param([string]$Url)
  try {
    Invoke-WebRequest -Uri $Url -TimeoutSec 2 -UseBasicParsing -ErrorAction Stop | Out-Null
    return $true
  } catch {
    return $false
  }
}

function Wait-For-App {
  param([int]$Port, [int]$Timeout = 60)

  $elapsed = 0
  while ($elapsed -lt $Timeout) {
    if (Http-Ok "http://127.0.0.1:$Port/") {
      return $true
    }
    Start-Sleep -Seconds 2
    $elapsed += 2
  }
  return $false
}

function Print-Access-Info {
  $port = Published-Port
  Write-Host ""
  Write-Ok "Application is available at: http://localhost:$port"
  Write-Info "Project directory: $ProjectRoot"
}

function Print-Common-Commands {
  Write-Host ""
  Write-Info "Management scripts (run from the project root):"
  Write-Host "  .\scripts\start.ps1      start the app"
  Write-Host "  .\scripts\stop.ps1       stop the app"
  Write-Host "  .\scripts\restart.ps1    restart the app"
  Write-Host "  .\scripts\logs.ps1       follow logs"
  Write-Host "  .\scripts\status.ps1     check status"
  Write-Host "  .\scripts\update.ps1     rebuild with the latest source"
}