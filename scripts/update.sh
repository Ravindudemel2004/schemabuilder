#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Update Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/update.sh       # rebuild image with current source, restart app
#   ./scripts/update.sh --pull # also pull the latest source via git (fast-forward only)
#
# This is idempotent and preserves volumes and configuration.

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$PROJECT_ROOT"

PULL=false

for arg in "$@"; do
  case "$arg" in
    --pull) PULL=true ;;
    -h|--help)
      echo "Usage: $0 [--pull]"
      exit 0
      ;;
    *) die "Unknown option: $arg" ;;
  esac
done

section "MongoDB Schema Builder - Update"

require_docker_cli
require_docker_daemon
require_compose

if $PULL; then
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    die "Not a git repository - cannot pull."
  fi
  if [ -n "$(git status --porcelain)" ]; then
    die "Working tree has local changes. Commit or stash them before pulling."
  fi
  info "Pulling latest source (fast-forward only)..."
  git pull --ff-only
fi

ensure_env_file
local_port="$(app_port)"

info "Rebuilding Docker image..."
docker_compose build --pull

info "Restarting containers..."
docker_compose up -d

if wait_for_app "$local_port" 90; then
  ok "Application is healthy!"
else
  warn "Application did not respond within 90s."
fi

print_access_info
print_common_commands