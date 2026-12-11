#!/usr/bin/env bash
fm_freehand_process_matches() {  # <args> [pid]
  local args=${1:-} pid=${2:-} word first=1 module=0
  local words=()
  if [ -n "$pid" ] && [ -r "/proc/$pid/cmdline" ]; then
    while IFS= read -r -d '' word; do words+=("$word"); done < "/proc/$pid/cmdline"
  else
    read -r -a words <<< "$args"
  fi
  for word in ${words[@]+"${words[@]}"}; do
    if [ "$first" = 1 ]; then
      first=0
      case "${word##*/}" in
        freehand) return 0 ;;
        python|python[0-9]*) ;;
        *) return 1 ;;
      esac
      continue
    fi
    if [ "$module" = 1 ]; then
      [ "$word" = freehand ] && return 0
      return 1
    fi
    case "$word" in
      -m) module=1; continue ;;
      -c) return 1 ;;
      -*) continue ;;
    esac
    [ "${word##*/}" = freehand ] && return 0
    return 1
  done
  return 1
}
