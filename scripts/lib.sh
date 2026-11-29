#!/usr/bin/env bash
# ============================================================================
# Shared helpers for MongoDB Schema Builder management scripts.
# Sourced by install.sh, start.sh, stop.sh, restart.sh, logs.sh,
# status.sh and update.sh - do not execute this file directly.
# ============================================================================

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -t 1 ]; then
  C_INFO="\033[0;36m"
  C_OK="\033[0;32m"
  C_WARN="\033[0;33m"
  C_ERR="\033[0;31m"
  C_BOLD="\033[1m"
  C_RESET="\033[0m"
else
  C_INFO=""; C_OK=""; C_WARN=""; C_ERR=""; C_BOLD=""; C_RESET=""
fi

info()    { printf '%b[INFO]%b %s\n'  "$C_INFO" "$C_RESET" "$*"; }
ok()      { printf '%b[OK]%b %s\n'    "$C_OK"   "$C_RESET" "$*"; }
warn()    { printf '%b[WARN]%b %s\n'  "$C_WARN" "$C_RESET" "$*"; }
err()     { printf '%b[ERROR]%b %s\n' "$C_ERR"  "$C_RESET" "$*" >&2; }
section() { printf '\n%b==> %s%b\n'   "$C_BOLD" "$*" "$C_RESET"; }
die()     { err "$*"; exit 1; }

# --- Docker / Docker Compose ------------------------------------------------

require_docker_cli() {
  if ! command -v docker >/dev/null 2>&1; then
    err "Docker is not installed or not on PATH."
    echo "  Install Docker: https://docs.docker.com/get-docker/"
    exit 1
  fi
}

require_docker_daemon() {
  if docker info >/dev/null 2>&1; then
    return 0
  fi

  if docker info 2>&1 | grep -qi "permission denied"; then
    err "You do not have permission to access the Docker daemon."
    echo "  Add your user to the 'docker' group, then log out and back in:"
    echo "    sudo usermod -aG docker \"\$USER\""
  else
    err "Docker is installed but the daemon is not running."
    echo "  Linux:  sudo systemctl start docker"
    echo "  macOS:  open -a Docker"
  fi
  exit 1
}

# Run "docker compose" (v2) or fall back to "docker-compose" (v1).
docker_compose() {
  if docker compose version >/dev/null 2>&1; then
    docker compose "$@"
  elif command -v docker-compose >/dev/null 2>&1; then
    docker-compose "$@"
  else
    die "Docker Compose is not available. Install the Compose plugin: https://docs.docker.com/compose/install/"
  fi
}

require_compose() {
  if docker compose version >/dev/null 2>&1; then
    return 0
  fi
  if command -v docker-compose >/dev/null 2>&1; then
    warn "Using legacy 'docker-compose' (v1). Consider upgrading to the Compose plugin."
    return 0
  fi
  die "Docker Compose is not installed. See https://docs.docker.com/compose/install/"
}

# --- Environment file -------------------------------------------------------

ensure_env_file() {
  if [ -f ".env" ]; then
    return 0
  fi
  if [ -f ".env.example" ]; then
    cp ".env.example" ".env"
    ok "Created .env from .env.example (an existing .env is never overwritten)."
  else
    printf 'APP_PORT=8080\nIMAGE_TAG=local\nCOMPOSE_PROJECT_NAME=schema-builder\n' > ".env"
    warn ".env.example was missing - created .env with default values."
  fi
}

# Read KEY from .env, falling back to a default. Never prints an error.
env_get() {
  local key="$1" fallback="${2:-}" value=""
  if [ -f ".env" ]; then
    value="$(grep -E "^[[:space:]]*${key}=" ".env" 2>/dev/null | tail -n 1 | cut -d= -f2- | tr -d '\r' || true)"
    value="$(printf '%s' "$value" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e 's/^"//' -e 's/"$//' -e "s/^'//" -e "s/'$//")"
  fi
  printf '%s' "${value:-$fallback}"
}

validate_port() {
  local port="$1"
  case "$port" in
    ''|*[!0-9]*) die "Invalid APP_PORT '$port' in .env - it must be a number between 1 and 65535." ;;
  esac
  if [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
    die "Invalid APP_PORT '$port' in .env - it must be between 1 and 65535."
  fi
}

app_port() {
  local port
  port="$(env_get APP_PORT 8080)"
  validate_port "$port"
  printf '%s' "$port"
}

# Actual host port published by Compose (falls back to APP_PORT).
published_port() {
  local mapped
  mapped="$(docker_compose port app 80 2>/dev/null | head -n 1 | tr -d '\r' || true)"
  if [ -n "$mapped" ]; then
    printf '%s' "${mapped##*:}"
  else
    app_port
  fi
}

# --- Container helpers ------------------------------------------------------

container_id() {
  docker_compose ps -q app 2>/dev/null | head -n 1 | tr -d '\r'
}

container_health() {
  local cid
  cid="$(container_id)"
  [ -n "$cid" ] || return 1
  docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}{{.State.Status}}{{end}}' "$cid" 2>/dev/null || true
}

http_ok() {
  local url="$1"
  if command -v curl >/dev/null 2>&1; then
    curl -fsS -o /dev/null --max-time 2 "$url" 2>/dev/null
  elif command -v wget >/dev/null 2>&1; then
    wget -q -O /dev/null --timeout=2 "$url" 2>/dev/null
  else
    # No HTTP client: rely on the Docker healthcheck instead.
    [ "$(container_health)" = "healthy" ]
  fi
}

# Wait until the app answers on localhost:<port> or its healthcheck passes.
wait_for_app() {
  local port="$1" timeout="${2:-60}" elapsed=0
  while [ "$elapsed" -lt "$timeout" ]; do
    if http_ok "http://127.0.0.1:${port}/"; then
      return 0
    fi
    sleep 2
    elapsed=$((elapsed + 2))
  done
  return 1
}

print_access_info() {
  local port
  port="$(published_port)"
  echo ""
  ok "Application is available at: http://localhost:${port}"
  info "Project directory: $PROJECT_ROOT"
}

print_common_commands() {
  echo ""
  info "Management scripts (run from the project root):"
  echo "  ./scripts/start.sh      start the app"
  echo "  ./scripts/stop.sh       stop the app"
  echo "  ./scripts/restart.sh    restart the app"
  echo "  ./scripts/logs.sh       follow logs"
  echo "  ./scripts/status.sh     check status"
  echo "  ./scripts/update.sh     rebuild with the latest source"
}
