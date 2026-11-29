# ============================================================================
# MongoDB Schema Builder - Restart Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\restart.ps1

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Push-Location $ProjectRoot

try {
  Write-Section "MongoDB Schema Builder - Restart"

  Require-Docker
  Require-Compose
  Ensure-EnvFile

  $port = App-Port

  Write-Info "Restarting containers..."
  Invoke-Compose restart app

  if (Wait-For-App $port 90) {
    Write-Ok "Application is healthy!"
  } else {
    Write-Warn "Application did not respond within 90s."
  }

  Print-Access-Info
}
catch {
  Write-Err "Restart failed: $_"
  exit 1
}
finally {
  Pop-Location
}