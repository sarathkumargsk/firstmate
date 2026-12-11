#!/usr/bin/env bash
fm_freehand_python() {  # <freehand-bin>
  local line py
  [ -f "$1" ] && [ -r "$1" ] || return 1
  IFS= read -r line < "$1" || return 1
  case "$line" in
    '#!/'*) py=${line#\#!} ;;
    *) return 1 ;;
  esac
  py=${py%% *}
  case "${py##*/}" in
    python|python[0-9]*) ;;
    *) return 1 ;;
  esac
  [ -x "$py" ] || return 1
  printf '%s' "$py"
}

fm_freehand_trust() {  # <freehand-bin> <worktree>
  local py
  py=$(fm_freehand_python "$1") || return 1
  # shellcheck disable=SC2016
  "$py" -I -c '
import sys
from pathlib import Path
from freehand import session
folder = Path(sys.argv[1])
session.set_trust(folder, True)
sys.exit(0 if session.trust(folder) is True else 1)
' "$2" </dev/null >/dev/null 2>&1
}

fm_freehand_model_validate() {  # <freehand-bin> <model>
  local bin=$1 model=$2 listing ids rc=0 bound=${FM_FREEHAND_MODELS_TIMEOUT:-15}
  case "$bound" in ''|*[!0-9]*|0*) bound=15 ;; esac
  [ -n "$model" ] && [ "$model" != default ] || return 0
  listing=$(fm_run_timed "$bound" "$bin" models 2>/dev/null < /dev/null) || rc=$?
  if [ "$rc" -ne 0 ] || [ -z "$listing" ]; then
    if [ "$rc" -eq 124 ]; then
      echo "notice: 'freehand models' did not answer within ${bound}s; launching with --model '$model' unvalidated" >&2
    else
      echo "notice: 'freehand models' listing is unreachable (exit $rc); launching with --model '$model' unvalidated" >&2
    fi
    return 0
  fi
  ids=$(printf '%s\n' "$listing" | awk 'NF { print $1 }')
  if [ -z "$ids" ]; then
    echo "notice: 'freehand models' listed nothing; launching with --model '$model' unvalidated" >&2
    return 0
  fi
  printf '%s\n' "$ids" | grep -qxF -- "$model" && return 0
  echo "error: freehand model '$model' is not listed by 'freehand models'; choose a listed model or omit --model" >&2
  return 1
}
