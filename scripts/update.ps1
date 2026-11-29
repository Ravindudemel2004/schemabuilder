# ============================================================================
# MongoDB Schema Builder - Update Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\update.ps1
#   powershell -ExecutionPolicy Bypass -File .\scripts\update.ps1 --pull

param(
  [switch]$Pull
)

$ErrorActionPreference = 'Stop'
. "$PSScriptRoot\lib.ps1"

Push-Location $ProjectRoot

try {
  Write-Section "MongoDB Schema Builder - Update"

  Require-Docker
  Require-Compose

  if ($Pull) {
    if (-not (Test-Path ".git")) {
      Write-Err "Not a git repository - cannot pull."
      exit 1
    }
    $status = git status --porcelain 2>$null
    if ($status) {
      Write-Err "Working tree has local changes. Commit or stash them before pulling."
      exit 1
    }
    Write-Info "Pulling latest source (fast-forward only)..."
    git pull --ff-only
    if ($LASTEXITCODE -ne 0) {
      Write-Err "git pull failed. Resolve the error above and try again."
      exit 1
    }
  }

  Ensure-EnvFile
  $port = App-Port

  Write-Info "Rebuilding Docker image..."
  Invoke-Compose build --pull

  Write-Info "Restarting containers..."
  Invoke-Compose up -d

  if (Wait-For-App $port 90) {
    Write-Ok "Application is healthy!"
  } else {
    Write-Warn "Application did not respond within 90s."
  }

  Print-Access-Info
  Print-Common-Commands
}
catch {
  Write-Err "Update failed: $_"
  exit 1
}
finally {
  Pop-Location
}