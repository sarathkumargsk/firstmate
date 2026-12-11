#!/usr/bin/env bash
# Register or release a Freehand worker pane with Herdr, which ships no Freehand
# detection, so the pane reads as a live agent between launch and exit.
# Usage: fm-freehand-herdr.sh report|release
# A no-op outside a Herdr pane (HERDR_ENV=1 with HERDR_PANE_ID); never fails.
case "${1:-}" in
  report) set -- report-agent --state idle ;;
  release) set -- release-agent ;;
  -h|--help) sed -n '2,5{s/^# \{0,1\}//;p;}' "$0"; exit 0 ;;
  *) echo 'usage: fm-freehand-herdr.sh report|release' >&2; exit 2 ;;
esac
[ "${HERDR_ENV:-}" = 1 ] && [ -n "${HERDR_PANE_ID:-}" ] || exit 0
verb=$1
shift
"${HERDR_BIN_PATH:-herdr}" pane "$verb" "$HERDR_PANE_ID" --source firstmate:freehand --agent freehand "$@" >/dev/null 2>&1 || true
exit 0
