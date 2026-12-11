# Freehand

Verified on 2026-12-11 with Freehand 0.1.5 (`freehand`, a uv-installed Python console script) signed in with a ChatGPT plan on macOS, through tmux and a named Herdr 0.9.5 lab session.
The router owns the crewmate/scout-only boundary; primary and secondmate integration is unsupported.
[Verification evidence](../../../../../docs/verification/freehand.md) and its live guard refresh the vendor facts below.

## Operating facts

| Fact | Value |
|---|---|
| Launch | `freehand [--model <id>] [--effort <level>] "<first message>"`; a positional word that is not a subcommand becomes the first prompt, which carries the typed launch brief. |
| Busy state | The session journal (`<FREEHAND_HOME>/sessions/<id>/log/journal.jsonl`): a non-`context_only` `user` record opens a turn, an `interrupt` or `turn_end` record closes it, and a successful reply writes no journal close, so `.state/meta.json` saved with a status other than `running` and `t0 + elapsed_s` past the open settles it. `../../../../../bin/fm-busy-lib.sh` owns the fold as the `freehand-journal` pull source; nothing is armed. |
| Session binding | `state/<id>.freehand-session` names the sessions root, the physical worktree path, and the sessions that already existed; the one new interactive session whose `session.json` `cwd` is that worktree is the task's. |
| Hook channel | None used: hooks live only in the global `config.json`, and there is no turn-start hook. |
| Exit command | `/quit` (alias `/exit`, or Ctrl-D); one Enter on the slash popup exits and prints `Session saved · ... · freehand -c resumes it here (or --resume <id>)`. |
| Interrupt | One Esc cancels a running turn, prints `Interrupted · tell the model what to do instead`, journals `interrupt`, and leaves the composer empty; Esc on an idle composer does nothing. The cancelled turn's running shell command is not killed and runs to completion. |
| Resume | `freehand -c` continues the folder's latest session and `--resume <id>` a named one; relaunch does not use either. |
| Model flag | `--model <id>`; `freehand models` lists the ids (`slug  (Name)` lines) and `../../../../../bin/fm-spawn.sh` refuses an unlisted id, launching unvalidated only when the listing cannot be read. |
| Effort flag | `--effort none\|low\|medium\|high\|xhigh\|max`; Firstmate passes low through max. An effort a model does not take exits 2 before the TUI starts (the `-sol` 6.1/6.2 and `-astra` models start at `low`). |
| Marker | Bash tool children carry `FREEHAND_SESSION=<session dir>`; anchored `freehand` script or `-m freehand` ancestry must agree, so the marker alone never names the adapter. |
| Trust dialog | `Do you trust the files in this folder?` on the first run in an untrusted repository. The spawn pre-registers the worktree with Freehand's own locked `session.set_trust`, which also lets the project's `AGENTS.md` and skills load. |
| Sign-in | The global `FREEHAND_HOME` (default `~/.freehand`) holds the rotating ChatGPT refresh token, so every worker shares it; a per-task home would break the sign-in. |
| Tool approval | None observed: shell and file tools ran without prompts. |
| Commit attribution | None observed in worker commits; the spawn-owned strip still applies. |

## Worker lifecycle limits

Each spawn adds the worktree to `projects` in the global Freehand `config.json`; teardown does not remove the entry, so stale entries for deleted worktrees accumulate harmlessly.
`meta.json` first persists after the first model call or tool result of a turn, so a fresh turn can show a stale `idle` from the previous turn; the fold reads that as busy because its save time predates the open.
Herdr 0.9.5 has no Freehand detection, so on Herdr the launch registers the pane as agent `freehand` from source `firstmate:freehand` in a constant `idle` state and releases it after exit (`../../../../../bin/fm-freehand-herdr.sh`); that registration only proves liveness.
A pane on any other backend is refused at spawn.

## Composer and steering

The composer is a bare `›` row between two `─` rules, with the footer `<model> · <effort>   ? for shortcuts` under it.
The idle placeholder `Ask anything · / commands · @ files` and the running-turn placeholder `Write to the model; it reads this before its next step` render in palette grey `38;5;247`, and typed text renders in the default foreground.
`../../../../../bin/fm-composer-lib.sh` strips that grey only when the caller names the recorded harness `freehand`, so both placeholders read `empty` and a typed draft `pending`; without the harness name the placeholders stay `pending`, never a false `empty`.
Text sent while a turn runs is queued (`enter queues a message`) and read before the model's next step.
The delivery busy signature is the status row's `· esc to interrupt` and the footer's `enter queues a message`.
The `../../../../../bin/fm-task-inbox-lib.sh` doorbell was read and acknowledged through real `fm-send` on tmux and Herdr.

## Primary integration

No primary Stop guard, watcher protocol, pre-tool protection, or session-start contract was verified for Freehand.
Do not launch a primary or secondmate with this adapter.
Its ACP server, browser interface, API-key providers (`--provider`), and quota integration are outside this verification.
