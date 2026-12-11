#!/usr/bin/env bash
set -u
# shellcheck source=tests/fixtures.sh
. "$(dirname "${BASH_SOURCE[0]}")/fixtures.sh"
# shellcheck source=bin/fm-control-lib.sh
. "$ROOT/bin/fm-control-lib.sh"
# shellcheck source=bin/fm-busy-lib.sh
. "$ROOT/bin/fm-busy-lib.sh"
# shellcheck source=bin/fm-composer-lib.sh
. "$ROOT/bin/fm-composer-lib.sh"
# shellcheck source=bin/fm-agent-process-lib.sh
. "$ROOT/bin/fm-agent-process-lib.sh"
# shellcheck source=bin/fm-freehand-process-lib.sh
. "$ROOT/bin/fm-freehand-process-lib.sh"
command -v jq >/dev/null 2>&1 || { echo 'skip: jq not installed'; exit 0; }
TMP_ROOT=$(fm_test_tmproot fm-freehand-harness)
HARNESS="$ROOT/bin/fm-harness.sh"
unset CLAUDECODE PI_CODING_AGENT GROK_AGENT CURSOR_AGENT CURSOR_INVOKED_AS GEMINI_CLI FM_OMP_HARNESS ATLASSIAN_AGENT_TYPE ROVODEV_CLI FM_HERMES_HARNESS FREEHAND_SESSION FREEHAND_HOME HERDR_ENV HERDR_PANE_ID HERDR_BIN_PATH

for args in '/Users/u/.local/share/uv/tools/freehand-ai/bin/python /Users/u/.local/bin/freehand' \
  'python -m freehand' 'python3.12 -I /x/freehand --model m' 'freehand' '/opt/bin/freehand -c'; do
  fm_freehand_process_matches "$args" || fail "Freehand process not recognized: $args"
done
for args in 'python /x/other freehand' 'bash freehand' 'python -c freehand' 'freehand-helper' 'python -m freehandx' ''; do
  ! fm_freehand_process_matches "$args" || fail "unrelated process claimed Freehand: $args"
done
[ "$(fm_agent_process_classify python3.12 python 'python /Users/u/.local/bin/freehand --model gpt-6-luna')" = agent ] || fail 'liveness lost Freehand'
[ "$(fm_agent_process_classify python3.12 python 'python /x/other.py freehand')" = other ] || fail 'liveness claims an unrelated Python program'
mkdir -p "$TMP_ROOT/names"
for name in freehand freehand-helper; do ln -s /bin/bash "$TMP_ROOT/names/$name"; done
# shellcheck disable=SC2016
out=$(CLAUDECODE=1 FREEHAND_SESSION="$TMP_ROOT/s" "$TMP_ROOT/names/freehand" -c '"$1"; :' _ "$HARNESS")
[ "$out" = freehand ] || fail "native Freehand ancestry must beat foreign CLAUDECODE: $out"
# shellcheck disable=SC2016
out=$(FREEHAND_SESSION="$TMP_ROOT/s" "$TMP_ROOT/names/freehand-helper" -c '"$1"; :' _ "$HARNESS")
[ "$out" != freehand ] || fail 'unrelated freehand-helper claimed the adapter'
pass 'Freehand process identity, anchored liveness and tool ancestry'

fm_control_harness_supported freehand || fail 'control plane does not list freehand'
[ "$(fm_control_harness_family freehand)" = freehand ] || fail 'wrong family'
[ "$(fm_control_interrupt_transport freehand)" = key ] || fail 'wrong transport'
[ "$(fm_control_interrupt_key freehand)" = Escape ] || fail 'wrong interrupt key'
[ "$(fm_control_interrupt_repeat freehand)" = 1 ] || fail 'Freehand interrupts on a single Escape'
[ -z "$(fm_control_interrupt_clear_key freehand)" ] || fail 'Freehand must not erase a composer draft'
[ -z "$(fm_control_interrupt_arm_signal freehand)" ] || fail 'unexpected arm signal'
[ -z "$(fm_control_interrupt_hazard_signal freehand)" ] || fail 'unexpected hazard signal'
[ "$(fm_control_interrupt_ack_source freehand)" = none ] || fail 'wrong ack source'
[ "$(fm_control_exit_command freehand)" = /quit ] || fail 'wrong exit command'
fm_control_harness_supports_kind freehand ship || fail 'ship refused'
fm_control_harness_supports_kind freehand scout || fail 'scout refused'
! fm_control_harness_supports_kind freehand secondmate || fail 'secondmate accepted'
[ "$(fm_control_harness_wiring_paths freehand /unused /st w)" = /st/w.freehand-session ] || fail 'wiring path'
! "$ROOT/bin/fm-supervision-instructions.sh" --harness freehand >/dev/null 2>&1 || fail 'primary supervision accepted'
pass 'worker-only lifecycle tables'

esc=$'\033'
rule="${esc}[0m${esc}[38;5;240m────────────────────────────────────────${esc}[0m"
fscreen() {
  printf '%s\n' ' ' "$rule" "${esc}[0m${esc}[1m${esc}[38;5;141m› ${esc}[0m$1" "$rule" "${esc}[0m${esc}[38;5;247m  gpt-6-luna · medium${esc}[0m   ${esc}[0m${esc}[38;5;247m$2${esc}[0m"
}
caps=$'styled=1\ncursor=0\nidentity=0\nrows=0'
idle=$(fscreen "${esc}[38;5;247mAsk anything · / commands · @ files${esc}[0m" '? for shortcuts')
busy=$(fscreen "${esc}[38;5;247mWrite to the model; it reads this before its next step${esc}[0m" 'enter queues a message')
draft=$(fscreen 'hello typed' '? for shortcuts')
grey_draft=$(fscreen "${esc}[38;5;247mfix the tests${esc}[0m" '? for shortcuts')
[ "$(FM_COMPOSER_HARNESS=freehand fm_composer_classify_screen "$caps" "$idle")" = empty ] || fail 'idle composer not empty'
[ "$(FM_COMPOSER_HARNESS=freehand fm_composer_classify_screen "$caps" "$busy")" = empty ] || fail 'working composer placeholder not empty'
[ "$(FM_COMPOSER_HARNESS=freehand fm_composer_classify_screen "$caps" "$draft")" = pending ] || fail 'typed draft not preserved'
[ "$(fm_composer_classify_screen "$caps" "$draft")" = pending ] || fail 'typed draft not preserved without scope'
case "$(fm_composer_classify_screen "$caps" "$idle")" in
  empty) [ "$(fm_composer_classify_screen "$caps" "$grey_draft")" != empty ] || fail 'palette grey stripped outside the freehand scope' ;;
esac
[ "$(printf '%s\n' "${esc}[38;5;247mfix${esc}[0m" | FM_COMPOSER_HARNESS=freehand fm_composer_strip_ghost)" = '' ] || fail 'freehand scope keeps palette grey'
[ "$(printf '%s\n' "${esc}[38;5;247mfix${esc}[0m" | fm_composer_strip_ghost)" = fix ] || fail 'palette grey stripped without scope'
for signal in ' ● Thinking…  8s · ↓ 13 tokens · esc to interrupt' '  gpt-6-luna · medium   enter queues a message'; do
  printf '%s\n' "$signal" | fm_busy_lines_match freehand || fail "delivery signal lost: $signal"
done
! printf '› hello typed\n' | fm_busy_lines_match freehand || fail 'draft read busy'
! printf 'esc to cancel\n' | fm_busy_lines_match freehand || fail 'borrowed another harness signal'
pass 'composer placeholders, draft safety and delivery signals'

state="$TMP_ROOT/state"
sessions="$TMP_ROOT/fh-home/sessions"
ws="$TMP_ROOT/ws"
mkdir -p "$state" "$sessions" "$ws"
mksession() {  # <sid> <cwd> [interactive]
  mkdir -p "$sessions/$1/log" "$sessions/$1/.state"
  jq -n --arg cwd "$2" --argjson i "${3:-true}" '{cwd: $cwd, interactive: $i}' > "$sessions/$1/session.json"
}
setj() {  # <sid> <line>...
  local sid=$1; shift
  printf '%s\n' "$@" > "$sessions/$sid/log/journal.jsonl"
}
setm() { printf '%s\n' "$2" > "$sessions/$1/.state/meta.json"; }
cls() { fm_busy_classify tmux fake:w freehand w "$state"; }
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'unbound task not unknown'
mksession old "$ws"
mksession other "$TMP_ROOT/elsewhere"
mksession batch "$ws" false
{
  printf 'sessions_root=%s\n' "$sessions"
  printf 'workspace_root=%s\n' "$ws"
  printf 'prior_session=old\n'
} > "$state/w.freehand-session"
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'prior, foreign or headless session was bound'
mksession new "$ws"
[ "$(fm_busy_freehand_session "$state" w)" = "$sessions/new" ] || fail 'new session not bound'
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'missing journal not unknown'
setj new '{"kind":"user","ts":100,"context_only":true}'
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'context-only record opened a turn'
setj new '{"kind":"user","ts":100}'
[ "$(cls)" = 'busy freehand-journal' ] || fail 'opened turn without meta not busy'
setm new '{"status":"idle","t0":50,"elapsed_s":10}'
[ "$(cls)" = 'busy freehand-journal' ] || fail 'stale idle meta settled a new turn'
setm new '{"status":"running","t0":100,"elapsed_s":5}'
[ "$(cls)" = 'busy freehand-journal' ] || fail 'running meta not busy'
setm new '{"status":"idle","t0":100,"elapsed_s":12.5}'
[ "$(cls)" = 'idle freehand-journal' ] || fail 'saved turn end not idle'
setj new '{"kind":"user","ts":100}' '{"kind":"assistant","ts":110}' '{"kind":"user","ts":120}'
[ "$(cls)" = 'busy freehand-journal' ] || fail 'later prompt not busy'
setj new '{"kind":"user","ts":120}' '{"kind":"interrupt","ts":125}'
setm new '{"status":"running","t0":120,"elapsed_s":1}'
[ "$(cls)" = 'idle freehand-journal' ] || fail 'interrupt not settled'
setj new '{"kind":"user","ts":120}' '{"kind":"turn_end","ts":125}'
[ "$(cls)" = 'idle freehand-journal' ] || fail 'error turn end not settled'
setj new '{"kind":"user","ts":120}' 'not json'
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'malformed journal not unknown'
setj new '{"kind":"user","ts":120}'
setm new 'garbage'
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'malformed meta not unknown'
mksession twin "$ws"
[ "$(cls)" = 'unknown freehand-journal' ] || fail 'ambiguous sessions bound'
[ "$(fm_busy_sources_for_harness freehand)" = '' ] || fail 'freehand arms a trusted source'
pass 'journal fold binds the one new interactive session and settles on saved turn end'

fakeherdr="$TMP_ROOT/herdr-bin"
mkdir -p "$fakeherdr"
printf '#!/bin/sh\nprintf "%%s\\n" "$*" >> "%s"\n' "$TMP_ROOT/herdr.calls" > "$fakeherdr/herdr"
chmod +x "$fakeherdr/herdr"
: > "$TMP_ROOT/herdr.calls"
HERDR_BIN_PATH="$fakeherdr/herdr" "$ROOT/bin/fm-freehand-herdr.sh" report || fail 'report outside Herdr failed'
[ ! -s "$TMP_ROOT/herdr.calls" ] || fail 'a non-Herdr launch called herdr'
HERDR_ENV=1 HERDR_PANE_ID=w9:p9 HERDR_BIN_PATH="$fakeherdr/herdr" "$ROOT/bin/fm-freehand-herdr.sh" report || fail 'report failed'
HERDR_ENV=1 HERDR_PANE_ID=w9:p9 HERDR_BIN_PATH="$fakeherdr/herdr" "$ROOT/bin/fm-freehand-herdr.sh" release || fail 'release failed'
HERDR_ENV=1 HERDR_PANE_ID=w9:p9 HERDR_BIN_PATH=/nonexistent "$ROOT/bin/fm-freehand-herdr.sh" release || fail 'missing herdr failed the launch'
assert_grep 'pane report-agent w9:p9 --source firstmate:freehand --agent freehand --state idle' "$TMP_ROOT/herdr.calls" 'idle report missing'
assert_grep 'pane release-agent w9:p9 --source firstmate:freehand --agent freehand' "$TMP_ROOT/herdr.calls" 'release missing'
[ "$(grep -c . "$TMP_ROOT/herdr.calls")" = 2 ] || fail 'wrong Herdr report count'
! "$ROOT/bin/fm-freehand-herdr.sh" bogus 2>/dev/null || fail 'unknown verb accepted'
pass 'Herdr registration helper reports idle, releases, and is a no-op elsewhere'

case_dir="$TMP_ROOT/spawn"
fakebin=$(make_spawn_fakebin "$case_dir/fake" claude)
mkdir -p "$case_dir/py"
cat > "$case_dir/py/python3" <<EOF
#!/bin/sh
if [ "\$1" = -I ]; then
  printf '%s\n' "\$4" >> '$case_dir/trust.log'
  [ ! -e '$case_dir/trust.fail' ]
  exit
fi
[ "\$2" = models ] && printf '%s\n' 'gpt-6-luna  (GPT-6 Luna)' 'gpt-6-sol  (GPT-6 Sol)'
exit 0
EOF
chmod +x "$case_dir/py/python3"
printf '#!%s\n' "$case_dir/py/python3" > "$fakebin/freehand"
chmod +x "$fakebin/freehand"
home="$case_dir/home"
proj="$case_dir/project"
wt="$case_dir/wt"
fm_test_spawn_home "$home" freehand
fm_git_worktree "$proj" "$wt" freehand-test
fm_test_spawn_brief "$home" fh-worker
if ! out=$(FM_FAKE_LAUNCH_LOG="$case_dir/launch" fm_test_run_spawn "$home" "$wt" "$fakebin" fh-worker "$proj" --scout --harness freehand --model gpt-6-luna --effort medium 2>&1)
then fail "spawn failed: $out"; fi
launch=$(fm_test_launch_unframe "$(cat "$case_dir/launch")")
assert_contains "$launch" "'$fakebin/freehand' --model 'gpt-6-luna' --effort 'medium' " 'model or effort lost'
assert_contains "$launch" 'encode launch-brief' 'typed launch envelope lost'
assert_contains "$launch" 'env -u CLAUDECODE' 'CLAUDECODE not cleared'
assert_contains "$launch" '-u FREEHAND_SESSION' 'inherited FREEHAND_SESSION not cleared'
case "$launch" in *fm-freehand-herdr.sh*) fail 'tmux launch carries Herdr registration' ;; esac
assert_grep "$wt" "$case_dir/trust.log" 'trust not pre-registered for the worktree'
assert_grep "sessions_root=$home/user-home/.freehand/sessions" "$home/state/fh-worker.freehand-session" 'sessions root not bound'
assert_grep "workspace_root=$(cd "$wt" && pwd -P)" "$home/state/fh-worker.freehand-session" 'workspace not bound'
assert_absent "$home/state/fh-worker.busy-gen" 'freehand armed a busy record'
pass 'scout launch carries model, effort, typed brief, trust and session binding'

# shellcheck disable=SC2016
printf '#!/bin/sh\n[ "$1" = models ] && printf "%%s\\n" "gpt-6-luna  (GPT-6 Luna)" "gpt-6-sol  (GPT-6 Sol)"\nexit 0\n' > "$case_dir/models"
chmod +x "$case_dir/models"
printf '#!/bin/sh\nexit 3\n' > "$case_dir/models-down"
chmod +x "$case_dir/models-down"
(
  # shellcheck source=bin/fm-timeout-lib.sh
  . "$ROOT/bin/fm-timeout-lib.sh"
  # shellcheck source=bin/fm-freehand-lib.sh
  . "$ROOT/bin/fm-freehand-lib.sh"
  fm_freehand_model_validate "$case_dir/models" gpt-6-sol 2>/dev/null || fail 'listed model refused'
  fm_freehand_model_validate "$case_dir/models" default 2>/dev/null || fail 'default model refused'
  ! out=$(fm_freehand_model_validate "$case_dir/models" gpt-0-none 2>&1) || fail 'unlisted model accepted'
  assert_contains "$out" "freehand model 'gpt-0-none' is not listed" 'wrong model refusal'
  out=$(fm_freehand_model_validate "$case_dir/models-down" gpt-0-none 2>&1) || fail 'unreachable listing blocked the launch'
  assert_contains "$out" 'launching with --model' 'unvalidated launch not disclosed'
  [ "$(fm_freehand_python "$fakebin/freehand")" = "$case_dir/py/python3" ] || fail 'interpreter not read from the shebang'
  ! fm_freehand_python "$case_dir/models" || fail 'a non-Python shebang was accepted'
) || exit 1
touch "$case_dir/trust.fail"
fm_test_spawn_brief "$home" fh-untrusted
if out=$(fm_test_run_spawn "$home" "$wt" "$fakebin" fh-untrusted "$proj" --scout --harness freehand 2>&1)
then fail 'launch accepted without trust'; fi
assert_contains "$out" 'could not pre-register Freehand folder trust' 'wrong trust refusal'
rm -f "$case_dir/trust.fail"
if out=$(fm_test_run_spawn "$home" "$wt" "$fakebin" fh-sm "$proj" --secondmate --harness freehand 2>&1)
then fail 'Freehand secondmate launch accepted'; fi
assert_contains "$out" 'crewmate/scout adapter only' 'wrong secondmate refusal'
for backend in zellij cmux; do
  fm_test_spawn_brief "$home" "fh-$backend"
  if out=$(FM_FAKE_LAUNCH_LOG="$case_dir/fh-$backend.launch" fm_test_run_spawn "$home" "$wt" "$fakebin" "fh-$backend" "$proj" \
    --scout --harness freehand --backend "$backend" 2>&1)
  then fail "Freehand launch accepted on backend=$backend"; fi
  assert_contains "$out" "freehand is verified on the tmux and herdr backends only; backend=$backend" "wrong refusal on $backend: $out"
  assert_absent "$case_dir/fh-$backend.launch" "Freehand launched on $backend"
  assert_absent "$home/state/fh-$backend.meta" "refused $backend spawn left a task record"
done
pass 'unlisted model, missing trust, secondmate and unsupported backends are refused'
