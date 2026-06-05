---
name: stash-session
type: command
command: ./stash-session.nu
description: "Stashes the current pi session so it can be restored later, then terminates the session; restore it afterwards with /unstash-session."
keywords: [stash-session, stashed-sessions, session-stash, pi-resume, slash-command, scripting-bridge]
category: Engineering
subcategory: Pi
related:
  - unstash-session
  - stashed-sessions
  - stashed-sessions-session-start
---
# /stash-session

`/stash-session` stashes the current pi session so you can resume it later, then ends the session. It records the live session's id, path, working directory, and a UTC timestamp in `~/.pi/agent/stashed-sessions.json` and terminates the pi process so the session closes cleanly.

Invoke it with no arguments, as `/stash-session`. On success the result confirms the session was stashed in `~/.pi/agent/stashed-sessions.json` and points you to `/unstash-session` to restore it; when there is no live session it reports `no-session` and leaves the running session untouched.

Use it to pause a working pi session you want to pick up later, and bring it back with `/unstash-session`.