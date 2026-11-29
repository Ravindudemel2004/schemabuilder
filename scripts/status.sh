#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Status Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/status.sh
#
# Checks Docker, container health and HTTP reachability. Exits 0 when the
# application is healthy and running.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$PROJECT_ROOT"

section "MongoDB Schema Builder - Status"

require_docker_cli
require_docker_daemon
require_compose

ensure_env_file

local_port="$(app_port)"

container_running=false
cid="$(container_id)"
if [ -n "$cid" ]; then
  state="$(docker inspect -f '{{.State.Status}}' "$cid" 2>/dev/null || true)"
  health="$(container_health || true)"
  if [ "$state" = "running" ]; then
    container_running=true
  fi
  echo ""
  info "Container 'app': $state"
  if [ "$health" != "unhealthy" ] && [ -n "$health" ]; then
    echo "  Health: $health"
  fi
else
  info "Container 'app': not created yet (run ./scripts/start.sh first)."
fi

if [ "$container_running" = "true" ]; then
  if wait_for_app "$local_port" 10; then
    ok "Application is healthy and reachable."
    print_access_info
    exit 0
  else
    err "Application is running but not responding on port $local_port."
    exit 1
  fi
else
  err "Application is NOT running. Start it with: ./scripts/start.sh"
  exit 1
fi