---
name: search
type: command
command: ./search.nu
shortcut: ctrl+shift+f
description: "Search the project with ripgrep (rg --json) and pick a match; selecting one pastes its path:line into the editor."
keywords: [search, rg, ripgrep, grep, match, insert, slash-command, scripting-bridge]
category: Engineering
subcategory: Pi
related:
  - files
  - directories
picker:
  title: Search
  columns:
    - field: label
    - field: line
  split: true
  previewCommand: "bat --color=always --style=plain --wrap=never {path}"
  actions:
    - shortcut: enter
      effect: paste
      text: "{rel}:{line}"
      label: insert
---

`/search <query>` searches the session's working directory with ripgrep
(`rg --json --no-heading --line-number --column -n`, skipping `node_modules`,
`.git`, `.next`, `dist`, and `build`). In TUI mode a `/search` with a query
opens a split-pane picker: the match list on the left, the focused file's plain
content in the preview pane on the right; arrow keys move the selection and
refresh the preview, typing filters the list interactively, Enter pastes the
match's `path:line` (relative to the session cwd) into the pi editor, and Esc
cancels the overlay.

- The query may carry a `regex:` prefix (e.g. `regex:foo\.[a-z]+`) — the
  stripped pattern is passed to rg as a bare regex (rg is regex-by-default,
  so no extra flag is needed); or a `fixed:` prefix (e.g. `fixed:foo.bar`) —
  the stripped text is passed as a fixed-string search (`rg -F`). A plain
  query (no prefix) is a regex search.
- The split-pane preview pane shows the focused file with bat syntax highlighting:
  the `picker` block's `previewCommand` template
  (`bat --color=always --style=plain --wrap=never {path}`) is run on focus with
  the item's `path` interpolated in, and its stdout is rendered line-by-line in
  the right pane (5s timeout; a missing binary, an unreadable file, or a
  non-zero exit → empty preview, fail-open).
- A blank query (no arguments or only whitespace) returns
  `details.status: "empty-query"` with count 0. In TUI mode the picker still
  opens (the pick block carries `open: true`, so an empty item list opens the
  filterable picker — the user can type a query or cancel); in non-TUI modes the
  text line reads "Search: query required".
- Non-TUI modes (print/rpc/json): the picker is ignored and only the
  "Search: N matches" count line is surfaced.
- Read-only; no files are written.

Example: `/search component` lists every line matching the regex `component`
in the project.
