#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Stop Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/stop.sh           # stop containers (data is preserved)
#   ./scripts/stop.sh --remove  # remove containers and network (data preserved)
#
# Data is never deleted. To also remove Docker volumes (there are none in this
# project, but for safety): ./scripts/stop.sh --volumes

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$PROJECT_ROOT"

REMOVE_CONTAINERS=false
REMOVE_VOLUMES=false

for arg in "$@"; do
  case "$arg" in
    --remove)   REMOVE_CONTAINERS=true ;;
    --volumes)  REMOVE_VOLUMES=true ;;
    -h|--help)
      echo "Usage: $0 [--remove] [--volumes]"
      echo "  --remove   remove containers and network (data is preserved)"
      echo "  --volumes  also remove Docker volumes (destructive)"
      exit 0
      ;;
    *) die "Unknown option: $arg (use --remove or --volumes)" ;;
  esac
done

section "MongoDB Schema Builder - Stop"

require_docker_cli
require_docker_daemon
require_compose

info "Stopping application..."
if $REMOVE_CONTAINERS; then
  if $REMOVE_VOLUMES; then
    docker_compose down -v
  else
    docker_compose down
  fi
  ok "Containers and network removed (data preserved)."
else
  docker_compose stop
  ok "Application stopped."
fi

print_common_commands