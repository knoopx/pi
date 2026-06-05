---
name: stashed-sessions
type: command
command: ./stashed-sessions.nu
shortcut: ctrl+/
description: "Lists the pi sessions stashed with /stash-session, one line per session (project root, relative stash time, and a short hint). In TUI mode an item picker opens for selecting a session to restore. Read-only; use /unstash-session to restore one."
picker:
  title: "Stashed sessions"
  columns:
    - field: rel_time
      width: 5
      style: dim
    - field: label
      style: primary
    - field: project_root
      style: dim
      align: right
      width: 16
    
  actions:
    - shortcut: enter
      effect: run
      command: unstash-session
      args: "{id}"
    - shortcut: ctrl+a
      label: "restore all"
      effect: run
      command: unstash-session
      args: "--all"
keywords: [stashed-sessions, stashed-sessions-list, session-list, stash-session, scripting-bridge, slash-command, picker]
category: Engineering
subcategory: Pi
related:
  - stash-session
  - unstash-session
  - stashed-sessions-session-start
---
# /stashed-sessions

`/stashed-sessions` lists the pi sessions stashed with `/stash-session`, one line per session. Each line shows the session's project root, how long ago it was stashed, and a short hint (the first user message of the session), and the list closes with a count line. The full session id is kept in the result details so you can pass a prefix to `/unstash-session`.

Invoke it with no arguments, as `/stashed-sessions`. Sessions appear newest-first, and when nothing is stashed it reports `no-stashed-sessions`. It is read-only and changes no files.

Use it to see which sessions are parked and ready to resume, then pick one by id with `/unstash-session`.

## Picker

In TUI mode `/stashed-sessions` opens an item picker over the stashed sessions: the session's project root is the highlighted primary column, with the first user message and the relative stash time (right-aligned) as dim columns. Type to filter the list, Enter restores the focused session by running `/unstash-session` with that session id, `ctrl+a` restores everything by running `/unstash-session --all`, and Esc cancels. Non-TUI mode stays the plain text list.
