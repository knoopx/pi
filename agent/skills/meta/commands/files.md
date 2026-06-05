---
name: files
type: command
command: ./files.nu
shortcut: ctrl+p
description: "Browse project files (rg --files) and pick one; selecting one pastes its path into the editor."
keywords: [files, browse, pick, insert, file-finder, rg, slash-command, scripting-bridge]
category: Engineering
subcategory: Pi
related:
  - session-artifacts
picker:
  title: Files
  columns:
    - field: label
  split: true
  previewCommand: "bat --color=always --style=plain --wrap=never {path}"
  actions:
    - shortcut: enter
      effect: paste
      label: insert

    - shortcut: ctrl+e
      effect: run
      label: "edit"
      command: "edit-file"

---

`/files [filter]` lists every file in the session's working directory
(`rg --files --hidden`, skipping `node_modules` and `.git`), sorted by
last-modified time, most recent first. In TUI mode a bare `/files` opens a
split-pane picker: the file list on the left, the selected file's content in
the preview pane on the right; arrow keys move the selection and refresh the
preview, typing filters the list case-insensitively, Enter pastes the file's
path (relative to the session cwd) into the pi editor, and Esc cancels the
overlay.

- The optional filter argument narrows the list by a case-insensitive
  substring match against the file path.
- Binary files (images, audio, video, archives, compiled binaries, and fonts)
  are excluded from the picker.
- The split-pane preview pane shows the focused file with bat syntax highlighting:
  the `picker` block's `previewCommand` template
  (`bat --color=always --style=plain --wrap=never {path}`) is run on focus with
  the item's `path` interpolated in, and its stdout is rendered line-by-line in
  the right pane (5s timeout; a missing binary, an unreadable file, or a
  non-zero exit → empty preview, fail-open).
- Non-TUI modes (print/rpc/json): the picker is ignored and only the
  "Files: N" count line is surfaced.
- Read-only; no files are written.

Example: `/files component` lists the most recently modified files whose path
contains "component".
