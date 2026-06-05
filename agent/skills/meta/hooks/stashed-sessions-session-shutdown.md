---
name: stashed-sessions-session-shutdown
type: hook
event: session_shutdown
command: ./stashed-sessions-session-shutdown.nu
description: "Maintains the stashed-session list: on session_shutdown it prunes any entry whose sessionFile no longer exists on disk; the file is only written when something was actually pruned (an unchanged list produces no write, so the file is never auto-created); silent side effect (never emits)."
keywords: [stashed-sessions-session-shutdown, session_shutdown, hook, stashed-sessions-json, prune, session-stash, pi-resume, scripting-bridge]
category: Engineering
subcategory: Pi
related:
  - stashed-sessions-session-start
---
# stashed-sessions-session-shutdown (session_shutdown)

A `type: hook` skill for the `scripting-bridge` extension (event
`session_shutdown`): it keeps the shared stashed-session list
`~/.pi/agent/stashed-sessions.json` current as sessions close.

## Event

`session_shutdown` — Pi fires this right before the extension runtime is torn
down (quit, reload, or session replacement). The shared handler
`./stashed-sessions.nu` (registered twice, once per event) reads
`event.type` and, for this event, **prunes** stale entries from the stashed list.

## Behavior

- **Prune:** drops any entry whose `sessionFile` no longer exists on disk (the
  session JSONL was deleted or moved); entries with no `sessionFile` are kept.
- **Guarded write:** the file is only written when something was actually pruned;
  an empty or unchanged list produces no write, so the file is never auto-created.
  When a write does occur, the parent directory is created on demand and the file
  is written atomically (temp + move).
- A missing or unparseable stashed list is treated as `[]`.
- When the session id is empty the hook no-ops.

## Notes

- Pure side effect: the handler never writes to stdout (an empty stdout is a
  bridge no-op).
- The `/stash-session` command is the only way to add entries to the stashed list;
  this hook only maintains (prunes) it.
- The `session_start` twin (`stashed-sessions-session-start.md`, same handler)
  **removes** the matching entry when the session is active again, and a future
  `pi-resume` command consumes the list to restore a stashed session.
- Fail-open: any error leaves stdout empty and the bridge treats the event as
  a no-op.