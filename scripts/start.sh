#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Start Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/start.sh
#
# Starts the application via Docker Compose, waits for it to become healthy,
# and prints the access URL.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$PROJECT_ROOT"

section "MongoDB Schema Builder - Start"

require_docker_cli
require_docker_daemon
require_compose

ensure_env_file
local_port="$(app_port)"

info "Starting containers..."
docker_compose up -d

section "Waiting for service"
if wait_for_app "$local_port" 60; then
  ok "Application is healthy!"
else
  warn "Application did not respond within 60s."
  info "Logs: docker compose logs -f"
fi

print_access_info
print_common_commands