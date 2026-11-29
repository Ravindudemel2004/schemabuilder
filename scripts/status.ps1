# ============================================================================
# MongoDB Schema Builder - Status Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\status.ps1
#
# Checks Docker, container health and HTTP reachability.
# Exits 0 when the application is healthy and running.

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Push-Location $ProjectRoot

try {
  Write-Section "MongoDB Schema Builder - Status"

  Require-Docker
  Require-Compose
  Ensure-EnvFile

  $port = App-Port

  $cid = Container-Id
  $containerRunning = $false

  if ($cid) {
    $state = ""
    $health = Container-Health
    try {
      $state = (& docker inspect -f '{{.State.Status}}' "$cid" 2>$null).Trim()
    } catch { $state = "" }

    Write-Host ""
    Write-Info "Container 'app': $state"
    if ($health -and $health -ne "unhealthy") {
      Write-Host "  Health: $health"
    }

    if ($state -eq "running") {
      $containerRunning = $true
    }
  } else {
    Write-Host ""
    Write-Info "Container 'app': not created yet (run .\scripts\start.ps1 first)."
  }

  if ($containerRunning) {
    if (Wait-For-App $port 10) {
      Write-Ok "Application is healthy and reachable."
      Print-Access-Info
      exit 0
    } else {
      Write-Err "Application is running but not responding on port $port."
      exit 1
    }
  } else {
    Write-Err "Application is NOT running. Start it with: .\scripts\start.ps1"
    exit 1
  }
}
catch {
  Write-Err "Status check failed: $_"
  exit 1
}
finally {
  Pop-Location
}