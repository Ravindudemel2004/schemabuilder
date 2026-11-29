# ============================================================================
# MongoDB Schema Builder - Logs Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\logs.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\logs.ps1 --follow
#   powershell -ExecutionPolicy Bypass -File .\scripts\logs.ps1 --tail 500

param(
  [switch]$Follow,
  [int]$Tail = 200
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Push-Location $ProjectRoot

try {
  if (-not (Invoke-Compose ps -q app 2>$null | Select-Object -First 1)) {
    Write-Warn "No running container found for service 'app'."
    Write-Info "Start the app first: .\scripts\start.ps1"
    return
  }

  if ($Follow) {
    Invoke-Compose logs -f --tail "$Tail" app
  } else {
    Invoke-Compose logs --tail "$Tail" app
  }
}
catch {
  Write-Err "Logs failed: $_"
  exit 1
}
finally {
  Pop-Location
}