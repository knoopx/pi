---
name: unstash-session
type: command
command: ./unstash-session.nu
description: "Restores stashed pi sessions by opening a new window per session (resuming pi); an optional <id> argument restores just the matching session; a bare invocation in TUI mode opens an item picker (--all restores all)."
picker:
  title: "Unstash session"
  columns:
    - field: label
    - field: project_root
    - field: rel_time
  actions:
    - shortcut: enter
      effect: run
      args: "{id}"
    - shortcut: ctrl+a
      label: "restore all"
      effect: run
      args: "--all"
keywords: [unstash-session, stashed-sessions, session-unstash, pi-resume, kitten, slash-command, scripting-bridge, picker]
category: Engineering
subcategory: Pi
related:
  - stash-session
  - stashed-sessions
  - stashed-sessions-session-start
---
# /unstash-session

`/unstash-session` restores the pi sessions stashed with `/stash-session`, opening a new window that resumes each session. You can bring everything back at once, target a single session by id, or — in TUI mode — pick one from an item picker.

Invoke it as `/unstash-session` to restore every stashed session, or `/unstash-session <id>` where `<id>` is a session-id prefix (or a 1-based position in the list) to restore just that one. Adding `--dry-run` prints the commands it would run without executing any, and adding `--all` forces the restore-all path even in TUI mode (picker bypass). On success the result reports how many sessions were restored and how many were skipped; a launch that fails is reported by id rather than counted as restored, and an id that matches no stashed entry falls back to the on-disk session tree (below).

## On-disk fallback

When the id matches no entry in the stashed list, the command resolves it against the on-disk session tree (`~/.pi/agent/sessions/**/*.jsonl`), keeping the files whose filename stem carries the id as a substring. The working directory comes from the session header — the first JSON line of the file — and a header without a `cwd` is a hard failure for that file (reported, no launch). With one matching file the command restores that session exactly as it restores a stashed entry (a dry run prints the command, a real run launches it), noting in the text that the session was not in the stash list and adding `"source":"on-disk"` to the details. With no matching file the command reports `not-found`, noting that no on-disk session file carries the id either; with two or more it reports `ambiguous` with the candidate paths and launches nothing. The fallback reads the session tree only — the stash list stays exclusively `/stash-session`'s write domain and is never touched by the fallback.

## Picker

In TUI mode a bare `/unstash-session` opens an item picker over the stashed sessions instead of restoring them: the session's first user message is the highlighted primary column, with the project root and the relative stash time as dim columns. Type to filter the list, Enter selects the focused session (re-running the command with its id, restoring just that session), `ctrl+a` re-runs it with `--all` (restores everything), and Esc cancels. In non-TUI mode — or with an explicit id, `--dry-run`, or `--all` — the list stays plain text and the command runs directly as before.

Use it to bring back one or more stashed sessions; once a restored window opens, the `session_start` hook removes that session from the stashed list.