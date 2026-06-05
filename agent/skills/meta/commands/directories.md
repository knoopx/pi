---
name: directories
type: command
command: ./directories.nu
shortcut: ctrl+shift+p
description: "List project directories (derived from rg --files) and pick one; selecting one pastes its path into the editor."
keywords: [directories, browse, pick, insert, dir-finder, rg, slash-command, scripting-bridge]
category: Engineering
subcategory: Pi
related:
  - files
  - search
picker:
  title: Directories
  columns:
    - field: label
  actions:
    - shortcut: enter
      effect: paste
      label: insert
---

`/directories [filter]` lists the session's working directory's
directories — derived by taking the parent of every file that
`rg --files --hidden` (skipping `node_modules` and `.git`) reports —
deduped and sorted. In TUI mode a bare `/directories` opens a
single-pane item picker: arrow keys move the selection, typing filters
the list case-insensitively, Enter pastes the directory's path
(relative to the session cwd) into the pi editor, and Esc cancels the
overlay.

- The optional filter argument narrows the list by a case-insensitive
  substring match against the directory path.
- The picker is single-pane: the scripting-bridge preview loader only
  reads files (a fail-open file read), not directory listings, so the
  reference TypeScript command's split preview (`ls -1p` of the
  focused directory) is dropped in this port.
- Non-TUI modes (print/rpc/json): the picker is ignored and only the
  "Directories: N" count line is surfaced.
- Read-only; no files are written.

Example: `/directories components` lists the directories whose path
contains "components".
