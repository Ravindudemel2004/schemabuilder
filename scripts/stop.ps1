# ============================================================================
# MongoDB Schema Builder - Stop Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1 -Remove
#   powershell -ExecutionPolicy Bypass -File .\scripts\stop.ps1 -Remove -Volumes
#
# Data is never deleted unless -Volumes is explicitly passed.

param(
  [switch]$Remove,
  [switch]$Volumes
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Push-Location $ProjectRoot

try {
  Write-Section "MongoDB Schema Builder - Stop"

  Require-Docker
  Require-Compose

  if ($Remove) {
    if ($Volumes) {
      Write-Warn "Removing containers AND volumes (destructive)."
      Invoke-Compose down -v
      Write-Ok "Containers, network and volumes removed."
    } else {
      Write-Info "Removing containers and network (data preserved)..."
      Invoke-Compose down
      Write-Ok "Containers and network removed (data preserved)."
    }
  } else {
    Write-Info "Stopping application..."
    Invoke-Compose stop
    Write-Ok "Application stopped."
  }

  Print-Common-Commands
}
catch {
  Write-Err "Stop failed: $_"
  exit 1
}
finally {
  Pop-Location
}