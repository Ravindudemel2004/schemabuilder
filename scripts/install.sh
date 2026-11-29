#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Automated Installation Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/install.sh
#   bash scripts/install.sh
#
# What it does:
#   1. Detects the operating system
#   2. Checks for Docker CLI and daemon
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

set -euo pipefail

# Source shared helpers
# shellcheck source=lib.sh
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

# ---------- OS detection -----------------------------------------------------

detect_os() {
  local uname_s
  uname_s="$(uname -s)"
  case "$uname_s" in
    Linux)  OS="linux" ;;
    Darwin) OS="macos" ;;
    *) die "Unsupported operating system: $uname_s. This script supports Linux and macOS only." ;;
  esac
  info "Detected OS: $(uname -sr)"
}

# ---------- Docker installation helpers --------------------------------------

install_docker_linux() {
  if ! command -v apt-get >/dev/null 2>&1; then
    warn "Automatic Docker installation is only supported on apt-based distributions (Ubuntu, Debian, etc.)."
    return 1
  fi

  echo ""
  info "Docker can be installed using Docker's official convenience script:"
  info "  https://get.docker.com  (maintained by Docker Inc., served over HTTPS)"
  if [ -t 0 ]; then
    read -r -p "Run it now? This requires sudo and network access. [y/N]: " ans
    if [[ ! "$ans" =~ ^[Yy]$ ]]; then
      return 1
    fi
  else
    warn "Running non-interactively - cannot prompt for Docker installation."
    return 1
  fi

  local tmp
  tmp="$(mktemp)"
  info "Downloading official installation script..."
  if ! curl -fsSL https://get.docker.com -o "$tmp"; then
    err "Failed to download the Docker installation script."
    rm -f "$tmp"
    return 1
  fi

  info "Executing the Docker installation script (requires sudo)..."
  if ! sudo sh "$tmp"; then
    err "Docker installation script failed."
    rm -f "$tmp"
    return 1
  fi
  rm -f "$tmp"

  info "Adding your user to the 'docker' group (requires re-login to take effect)..."
  if [ -t 0 ]; then
    read -r -p "Run 'sudo usermod -aG docker \"\$USER\"' now? [y/N]: " ans
    if [[ "$ans" =~ ^[Yy]$ ]]; then
      sudo usermod -aG docker "$USER"
      warn "You must log out and back in (or restart) for the group change to apply."
    fi
  fi
}

install_docker_macos() {
  err "On macOS you must install Docker Desktop manually."
  info "Download Docker Desktop for Mac: https://www.docker.com/products/docker-desktop/"
  return 1
}

# ---------- Main -------------------------------------------------------------

main() {
  section "MongoDB Schema Builder - Automated Installation"
  info "Project root: $PROJECT_ROOT"
  cd "$PROJECT_ROOT"

  # 1. OS detection
  section "1/7 - Checking environment"
  detect_os

  # 2. Docker CLI
  section "2/7 - Checking Docker CLI"
  require_docker_cli
  ok "Docker CLI found: $(docker --version)"

  # 3. Docker daemon
  section "3/7 - Checking Docker daemon"
  if ! docker info >/dev/null 2>&1; then
    if [ "$OS" = "linux" ]; then
      if docker info 2>&1 | grep -qi "permission denied"; then
        err "You do not have permission to access the Docker daemon."
        echo "  Add your user to the 'docker' group, then log out and back in:"
        echo "    sudo usermod -aG docker \"\$USER\""
        exit 1
      fi
      warn "Docker daemon is not running."
      if [ -t 0 ] && command -v systemctl >/dev/null 2>&1; then
        read -r -p "Start Docker daemon now? (sudo systemctl start docker) [y/N]: " ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
          sudo systemctl start docker
          sleep 3
          docker info >/dev/null 2>&1 || { err "Docker daemon did not start."; exit 1; }
          ok "Docker daemon started."
        else
          exit 1
        fi
      else
        echo "  Linux: sudo systemctl start docker"
        exit 1
      fi
    elif [ "$OS" = "macos" ]; then
      warn "Docker Desktop is not running."
      if [ -t 0 ]; then
        read -r -p "Attempt to start Docker Desktop now? [y/N]: " ans
        if [[ "$ans" =~ ^[Yy]$ ]]; then
          open -a Docker
          info "Waiting for Docker Desktop to start (up to 120s)..."
          for i in {1..60}; do
            if docker info >/dev/null 2>&1; then
              ok "Docker Desktop is running."
              break
            fi
            sleep 2
            if [ "$i" -eq 60 ]; then
              err "Docker Desktop did not become ready in time."
              exit 1
            fi
          done
        else
          exit 1
        fi
      else
        err "Docker Desktop is not running. Please start it and re-run this script."
        exit 1
      fi
    fi
  fi
  ok "Docker daemon is running."

  # 4. Docker Compose
  section "4/7 - Checking Docker Compose"
  require_compose
  ok "Docker Compose is available."

  # 5. Environment file
  section "5/7 - Preparing environment"
  ensure_env_file
  local port
  port="$(app_port)"
  ok "Using APP_PORT=$port (from .env)"

  # 6. Build & start
  section "6/7 - Building and starting the application"
  info "Building Docker image..."
  docker_compose build --pull

  info "Starting containers..."
  docker_compose up -d

  # 7. Wait for service
  section "7/7 - Waiting for service to become healthy"
  if wait_for_app "$port" 60; then
    ok "Application is healthy!"
  else
    warn "Application did not respond within 60s."
    info "Check container status: docker compose ps"
    info "View logs:            docker compose logs -f"
  fi

  print_access_info
  print_common_commands
  echo ""
  ok "Installation completed successfully!"
}

main "$@"