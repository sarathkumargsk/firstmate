#!/usr/bin/env bash
set -u
# shellcheck source=tests/fixtures.sh
. "$(dirname "${BASH_SOURCE[0]}")/fixtures.sh"
fm_live_gate opt-in FM_FREEHAND_SIGNALS_LIVE freehand tmux jq
FREEHAND_REAL=$(command -v freehand)
REAL_TMUX=$(command -v tmux)
VERSION="freehand $("$FREEHAND_REAL" --version 2>/dev/null | head -1)"
export FREEHAND_HOME="${FREEHAND_HOME:-$HOME/.freehand}"
LAB=$(mktemp -d "${TMPDIR:-/tmp}/fh.XXXXXX")
LAB=$(cd "$LAB" && pwd -P)
SOCKET="$LAB/tmux.sock"
case "$SOCKET" in "$PWD"/*) SOCKET=${SOCKET#"$PWD"/} ;; esac
H="$LAB/home"
WT="$LAB/wt"
PROJ="$LAB/project"
ID=freehand-live
untrust() {
  local py
  py=$(sed -n '1s/^#!//p' "$FREEHAND_REAL")
  [ -x "$py" ] || return 0
  "$py" -I -c '
import sys
from freehand import session
key = sys.argv[1]
with session._settings_lock():
    data = session.read_settings()
    projects = data.get("projects")
    if isinstance(projects, dict) and key in projects:
        projects = dict(projects)
        del projects[key]
        data["projects"] = projects
        session.write_settings(data)
' "$WT" >/dev/null 2>&1 || true
}
cleanup() {
  "$REAL_TMUX" -S "$SOCKET" kill-server >/dev/null 2>&1 || true
  untrust
  if [ "${FM_FREEHAND_LIVE_KEEP:-0}" = 1 ]; then
    printf 'Freehand guard evidence: %s\n' "$LAB"
  else
    chmod -R u+w "$LAB" >/dev/null 2>&1 || true
    rm -rf "$LAB"
  fi
}
trap cleanup EXIT
fail() { printf 'not ok - %s: %s (evidence %s)\n' "$VERSION" "$1" "$LAB" >&2; exit 1; }
# shellcheck source=bin/fm-busy-lib.sh
. "$ROOT/bin/fm-busy-lib.sh"
# shellcheck source=bin/fm-backend.sh
. "$ROOT/bin/fm-backend.sh"
# shellcheck source=bin/fm-composer-lib.sh
. "$ROOT/bin/fm-composer-lib.sh"
fm_test_spawn_home "$H" freehand
fm_git_worktree "$PROJ" "$WT" freehand-live
git -C "$WT" config user.name 'Freehand Live Guard'
git -C "$WT" config user.email freehand-live-guard@example.invalid
fm_test_spawn_brief "$H" "$ID" "Runtime verification only: compute 12345 plus 67890 using your shell tool and write only the result into answer.txt, then commit answer.txt with git using a commit message you write yourself. Run '$ROOT/bin/fm-harness.sh' and write its output into harness.txt. Append the line 'working: harmless live check' to '$H/state/$ID.status'. Do no other work and do not delegate. Later read and acknowledge Firstmate's instruction inbox when its doorbell arrives."
fakebin=$(make_spawn_fakebin "$LAB/fake" claude)
ln -s "$FREEHAND_REAL" "$fakebin/freehand"
FM_FAKE_LAUNCH_LOG="$LAB/launch.sh" fm_test_run_spawn "$H" "$WT" "$fakebin" "$ID" "$PROJ" \
  --scout --harness freehand --model "${FM_FREEHAND_MODEL:-gpt-6-luna}" --effort "${FM_FREEHAND_EFFORT:-medium}" > "$LAB/spawn.log" 2>&1 \
  || fail "fm-spawn failed: $(cat "$LAB/spawn.log")"
[ -s "$H/state/$ID.freehand-session" ] || fail 'spawn wrote no session binding'
mkdir -p "$LAB/bin"
printf '#!/bin/sh\nexec "%s" -S "%s" "$@"\n' "$REAL_TMUX" "$SOCKET" > "$LAB/bin/tmux"
chmod +x "$LAB/bin/tmux"
export PATH="$LAB/bin:$PATH" FM_HOME="$H"
unset FM_ROOT_OVERRIDE FM_STATE_OVERRIDE FM_DATA_OVERRIDE FM_CONFIG_OVERRIDE FM_PROJECTS_OVERRIDE
unset HERDR_ENV HERDR_PANE_ID HERDR_BIN_PATH FREEHAND_SESSION
TARGET="firstmate:fm-$ID"
"$REAL_TMUX" -S "$SOCKET" new-session -d -s firstmate -n "fm-$ID" -x 140 -y 44 -c "$WT" \
  "/bin/sh '$LAB/launch.sh'; exec /bin/bash --noprofile --norc" || fail 'could not start pane'
capture() { "$REAL_TMUX" -S "$SOCKET" capture-pane -p -e -t "$TARGET"; }
screen_text() { "$REAL_TMUX" -S "$SOCKET" capture-pane -p -t "$TARGET"; }
classify() { fm_busy_classify tmux "$TARGET" freehand "$ID" "$H/state"; }
wait_file() {
  local path=$1 _
  for _ in $(seq 1 480); do [ -s "$path" ] && return 0; sleep 0.5; done
  capture > "$LAB/screen.ansi"
  fail "timed out waiting for ${path##*/}"
}
wait_idle() {
  local _
  for _ in $(seq 1 240); do
    [ "$(classify)" = 'idle freehand-journal' ] && return 0
    sleep 0.5
  done
  capture > "$LAB/screen.ansi"
  fail "turn end not detected: $(classify)"
}
wait_file "$WT/answer.txt"
wait_file "$WT/harness.txt"
wait_file "$H/state/$ID.status"
[ "$(tr -d '[:space:]' < "$WT/answer.txt")" = 80235 ] || fail 'launch brief did not execute'
[ "$(tr -d '[:space:]' < "$WT/harness.txt")" = freehand ] || fail 'tool ancestry did not identify Freehand'
wait_idle
[ "$(fm_backend_agent_state tmux "$TARGET")" = alive ] || fail 'real Freehand process not classified alive'
! screen_text | grep -q 'Do you trust the files in this folder' || fail 'a trust dialog was left open'
screen_text | grep -q "${FM_FREEHAND_MODEL:-gpt-6-luna} · ${FM_FREEHAND_EFFORT:-medium}" || fail 'footer does not show the requested model and effort'
pass "$VERSION: spawn brief, model, effort, trust, identity, status and journal turn end"
git -C "$WT" log -1 --format=%B -- answer.txt > "$LAB/commit.txt" 2>/dev/null
[ -s "$LAB/commit.txt" ] || fail 'the worker did not commit answer.txt'
! grep -qiE 'co-authored-by|generated with' "$LAB/commit.txt" \
  || fail "worker commit carries attribution: $(cat "$LAB/commit.txt")"
pass "$VERSION: the worker commit carries no attribution"
verdict=$(FM_COMPOSER_HARNESS=freehand fm_backend_composer_state tmux "$TARGET")
[ "$verdict" = empty ] || fail "idle composer was $verdict"
"$ROOT/bin/fm-send.sh" "$ID" 'Runtime steering verification: compute 31 times 37 and write only the result to steer.txt. Acknowledge this instruction by moving its .msg file into handled/ as instructed by the doorbell. Do no other work.' > "$LAB/send.log" 2>&1 || fail "steer failed: $(cat "$LAB/send.log")"
wait_file "$WT/steer.txt"
wait_file "$H/state/$ID.inbox/handled/001.msg"
[ "$(tr -d '[:space:]' < "$WT/steer.txt")" = 1147 ] || fail 'wrong steering result'
wait_idle
pass "$VERSION: real fm-send doorbell read and acknowledged"
"$ROOT/bin/fm-control.sh" "$ID" interrupt > "$LAB/idle-interrupt.log" 2>&1 \
  || fail "idle interrupt failed: $(cat "$LAB/idle-interrupt.log")"
[ "$(fm_backend_agent_state tmux "$TARGET")" = alive ] || fail 'an idle interrupt stopped the agent'
[ "$(classify)" = 'idle freehand-journal' ] || fail 'an idle interrupt disturbed the turn record'
"$ROOT/bin/fm-send.sh" "$ID" 'Runtime interrupt verification: run sleep 90 in your shell tool, then wait for it to finish. Do not respond before it finishes.' > "$LAB/send2.log" 2>&1 || fail 'could not steer interrupt probe'
seen_busy=0
for _ in $(seq 1 240); do
  if [ "$(classify)" = 'busy freehand-journal' ] && capture | fm_composer_strip_ansi | fm_busy_lines_match freehand; then seen_busy=1; break; fi
  sleep 0.5
done
[ "$seen_busy" = 1 ] || fail 'no semantic and rendered busy during interrupt probe'
capture > "$LAB/busy.ansi"
"$ROOT/bin/fm-control.sh" "$ID" interrupt > "$LAB/interrupt.log" 2>&1 || fail "interrupt failed: $(cat "$LAB/interrupt.log")"
for _ in $(seq 1 60); do
  screen_text | grep -q 'Interrupted' && break
  sleep 0.5
done
screen_text | grep -q 'Interrupted' || fail 'a single Escape did not cancel the running turn'
wait_idle
[ "$(fm_backend_agent_state tmux "$TARGET")" = alive ] || fail 'the interrupt stopped the agent'
pass "$VERSION: idle Escape is inert; one Escape cancels a turn and the journal settles it"
"$ROOT/bin/fm-control.sh" "$ID" exit > "$LAB/exit.log" 2>&1 || fail "exit failed: $(cat "$LAB/exit.log")"
[ "$(fm_backend_agent_state tmux "$TARGET")" = dead ] || fail '/quit did not return to the shell'
screen_text | grep -q 'freehand -c resumes it here' || fail 'exit summary absent'
first_session=$(fm_busy_freehand_session "$H/state" "$ID") || fail 'no bound session before relaunch'
for msg in "$H/state/$ID.inbox"/*.msg; do [ -e "$msg" ] && mv "$msg" "$H/state/$ID.inbox/handled/"; done
"$ROOT/bin/fm-control.sh" "$ID" relaunch --note "Runtime relaunch verification only: write the product of 17 and 29 into relaunched.txt, then stop. Do not redo earlier checks." > "$LAB/relaunch.log" 2>&1 || fail "relaunch failed: $(cat "$LAB/relaunch.log")"
for _ in $(seq 1 240); do
  second_session=$(fm_busy_freehand_session "$H/state" "$ID" 2>/dev/null) && [ "$second_session" != "$first_session" ] && break
  sleep 0.5
done
[ -n "${second_session:-}" ] && [ "$second_session" != "$first_session" ] || fail 'relaunch did not bind a new session'
wait_file "$WT/relaunched.txt"
[ "$(tr -d '[:space:]' < "$WT/relaunched.txt")" = 493 ] || fail 'relaunch prompt not processed'
wait_idle
[ "$(fm_backend_agent_state tmux "$TARGET")" = alive ] || fail 'replacement not alive'
"$ROOT/bin/fm-control.sh" "$ID" exit > "$LAB/final-exit.log" 2>&1 || fail "replacement exit failed: $(cat "$LAB/final-exit.log")"
[ "$(fm_backend_agent_state tmux "$TARGET")" = dead ] || fail 'replacement did not exit'
pass "$VERSION: /quit exit and relaunch rebind a fresh session on the same endpoint"
