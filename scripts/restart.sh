#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Restart Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/restart.sh

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$PROJECT_ROOT"

section "MongoDB Schema Builder - Restart"

require_docker_cli
require_docker_daemon
require_compose

ensure_env_file
local_port="$(app_port)"

info "Restarting containers..."
docker_compose restart app

if wait_for_app "$local_port" 90; then
  ok "Application is healthy!"
else
  warn "Application did not respond within 90s."
fi

print_access_info