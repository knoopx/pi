---
name: projects
type: command
command: ./projects.nu
shortcut: ctrl+space
description: "Shows a TUI item picker of projects (org/repo dirs under ~/Projects) sorted by recent activity. Bound to ctrl+space. With no argument it picks a project; with a project path it lists that project's recent pi sessions (max 25, newest first). Read-only."
picker:
  title: "Projects"
  columns:
    - field: label
    - field: rel_time
keywords: [projects, project-picker, recent-sessions, pi-sessions, scripting-bridge, slash-command, picker]
category: Meta
subcategory: Pi
related:
  - stashed-sessions
  - unstash-session
---
# /projects

`/projects` (or `ctrl+space`) shows a TUI item picker of project directories (org/repo) under `~/Projects`, sorted by most-recent modification time. In non-TUI mode it prints a plain text list.

## MODE 1 — No argument

Lists all project repo paths (exactly two levels: `org/repo`) under `~/Projects`. Each entry shows the home-relative path and a relative modification time. Selecting a project in the picker (Enter) re-runs `/projects` with that project's absolute path as the argument, flipping into MODE 2.

## MODE 2 — Project path argument

When invoked with a project path (e.g. `/projects ~/Projects/org/repo` or via the picker's Enter action), it lists that project's recent pi sessions — up to 25, sorted by session-file modification time. Each entry shows the session's short id, the first user message as a hint, the relative time, and the project root. In TUI mode, selecting a session (Enter) pastes the session id into the pi editor so you can resume the session.

If no sessions match the project, a plain text notification says so — no picker is shown.

## Picker

In TUI mode the picker is a single-column list with dim `rel_time` (and `project_root` in MODE 2) columns. Type to filter. Enter is the primary action; Escape cancels. Non-TUI mode shows only the plain text list.
