# ============================================================================
# MongoDB Schema Builder - Start Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\start.ps1
#
# Starts the application via Docker Compose, waits for it to become healthy,
# and prints the access URL.

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Push-Location $ProjectRoot

try {
  Write-Section "MongoDB Schema Builder - Start"

  Require-Docker
  Require-Compose
  Ensure-EnvFile

  $port = App-Port

  Write-Info "Starting containers..."
  Invoke-Compose up -d

  Write-Section "Waiting for service"
  if (Wait-For-App $port 60) {
    Write-Ok "Application is healthy!"
  } else {
    Write-Warn "Application did not respond within 60s."
    Write-Info "Logs: docker compose logs -f"
  }

  Print-Access-Info
  Print-Common-Commands
}
catch {
  Write-Err "Start failed: $_"
  exit 1
}
finally {
  Pop-Location
}