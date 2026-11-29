# ============================================================================
# MongoDB Schema Builder - Automated Installation Script (Windows PowerShell)
# ============================================================================
# Usage:
#   powershell -ExecutionPolicy Bypass -File .\scripts\install.ps1
#
# What it does:
#   1. Checks for Docker CLI and daemon
#   2. Offers to start Docker Desktop if not running
#   3. Creates .env from .env.example if absent
#   4. Builds the Docker image
#   5. Starts the application via Docker Compose
#   6. Waits for the service to become healthy
#   7. Prints access information and useful commands
#
# Safety notes:
#   - Does NOT run automatically - you must execute this file explicitly.
#   - Never overwrites an existing .env file.
#   - Never executes privileged commands without explicit confirmation.
#   - Uses `docker compose up -d --build` which is idempotent.

$ErrorActionPreference = 'Stop'

# Dot-source the shared helpers
. "$PSScriptRoot\lib.ps1"

# Project root already set in lib.ps1 as $ProjectRoot
Push-Location $ProjectRoot

try {
  Write-Section "MongoDB Schema Builder - Automated Installation (Windows)"
  Write-Info "Project root: $ProjectRoot"

  # 1. Docker CLI
  Write-Section "1/7 - Checking Docker CLI"
  Require-Docker
  Write-Ok "Docker CLI found: $(docker --version 2>$null)"

  # 2. Docker daemon (with auto-start offer)
  Write-Section "2/7 - Checking Docker daemon"
  if (-not (Test-DockerDaemon)) {
    Write-Warn "Docker Desktop is not running."
    if ($Host.UI.RawUI) {  # running in a console, can prompt
      $ans = Read-Host "Attempt to start Docker Desktop now? [Y/n]"
      if ($ans -eq '' -or $ans -match '^[Yy]') {
        Write-Info "Starting Docker Desktop..."
        $desktopPaths = @(
          "$env:ProgramFiles\Docker\Docker\Docker Desktop.exe",
          "${env:ProgramFiles(x86)}\Docker\Docker\Docker Desktop.exe",
          "$env:LOCALAPPDATA\Docker\Docker Desktop.exe"
        )
        $started = $false
        foreach ($path in $desktopPaths) {
          if (Test-Path $path) {
            Start-Process -FilePath $path
            $started = $true
            break
          }
        }
        if (-not $started) {
          Write-Warn "Could not locate Docker Desktop.exe to start automatically."
          Write-Host "  Please start Docker Desktop manually and press Enter to continue."
          Read-Host | Out-Null
        } else {
          Write-Info "Waiting for Docker daemon to become ready (up to 120s)..."
          $ready = $false
          for ($i = 0; $i -lt 60; $i++) {
            if (Test-DockerDaemon) { $ready = $true; break }
            Start-Sleep -Seconds 2
          }
          if (-not $ready) {
            Write-Err "Docker daemon did not become ready in time."
            exit 1
          }
        }
      } else {
        Write-Err "Docker Desktop must be running to continue."
        exit 1
      }
    } else {
      Write-Err "Docker daemon is not running. Please start Docker Desktop and re-run this script."
      exit 1
    }
  }
  Write-Ok "Docker daemon is running."

  # 3. Docker Compose
  Write-Section "3/7 - Checking Docker Compose"
  Require-Compose
  Write-Ok "Docker Compose is available."

  # 4. Environment file
  Write-Section "4/7 - Preparing environment"
  Ensure-EnvFile
  $port = App-Port
  Write-Ok "Using APP_PORT=$port (from .env)"

  # 5. Build
  Write-Section "5/7 - Building Docker image"
  Write-Info "Building Docker image..."
  Invoke-Compose build --pull

  # 6. Start
  Write-Section "6/7 - Starting application"
  Write-Info "Starting containers..."
  Invoke-Compose up -d

  # 7. Wait for health
  Write-Section "7/7 - Waiting for service to become healthy"
  if (Wait-For-App $port 60) {
    Write-Ok "Application is healthy!"
  } else {
    Write-Warn "Application did not respond within 60s."
    Write-Info "Check container status: docker compose ps"
    Write-Info "View logs:            docker compose logs -f"
  }

  Print-Access-Info
  Print-Common-Commands
  Write-Host ""
  Write-Ok "Installation completed successfully!"

  exit 0
}
catch {
  Write-Err "Installation failed: $_"
  exit 1
}
finally {
  Pop-Location
}