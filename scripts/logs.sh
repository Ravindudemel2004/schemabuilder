#!/usr/bin/env bash
# ============================================================================
# MongoDB Schema Builder - Logs Script (Linux/macOS)
# ============================================================================
# Usage:
#   ./scripts/logs.sh                 # show last 200 lines
#   ./scripts/logs.sh --follow        # follow logs live
#   ./scripts/logs.sh --tail 500      # show last 500 lines

set -euo pipefail
. "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/lib.sh"

cd "$PROJECT_ROOT"

FOLLOW=false
TAIL=200
EXTRA=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    -f|--follow) FOLLOW=true; shift ;;
    --tail)
      [ "$#" -ge 2 ] || die "--tail requires a number"
      TAIL="$2"
      case "$TAIL" in ''|*[!0-9]*) die "--tail expects a number, got '$TAIL'" ;; esac
      shift 2
      ;;
    -h|--help)
      echo "Usage: $0 [--tail N] [--follow]"
      exit 0
      ;;
    *) EXTRA+=("$1"); shift ;;
  esac
done

require_docker_cli

if [ -n "$(container_id)" ]; then
  if [ "$FOLLOW" = "true" ]; then
    docker_compose logs -f --tail="$TAIL" app ${EXTRA[@]+"${EXTRA[@]}"}
  else
    docker_compose logs --tail="$TAIL" app ${EXTRA[@]+"${EXTRA[@]}"}
  fi
else
  warn "No running container found for service 'app'."
  info "Start the app first: ./scripts/start.sh"
fi