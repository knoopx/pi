# IDE Extension

A development environment extension for pi that provides code browsing, Codemapper analysis, and jujutsu workflows with split-panel TUI overlays.

## Features

- **Code browsing** - Browse symbols with syntax-highlighted source previews
- **Codemapper integration** - Inspect symbols, callers, callees, types, schema, and impact
- **Jujutsu integration** - Browse mutable changes, diff files, split/fixup/drop/new changes, and manage bookmarks
- **Operation log** - Browse and restore/undo jujutsu operations
- **Bookmark workflows** - Fuzzy bookmark picker, create bookmark from input, browse and push bookmarks (`name@remote`)
- **Move mode for changes** - Reorder mutable changes in the stack (`Ctrl+M`, then `↑/↓`, `Enter`)
- **Pull request browser** - Browse GitHub PRs with diff preview, checkout, approve, and merge
- **Symbol reference analysis** - Browse callers, callees, types, schema, and dependencies for any symbol via Codemapper
- **Pretty tools** - Re-registers the built-in `read`, `ls`, `find`, and `grep` tools with Shiki-highlighted call/result rendering
- **Rich diffs** - Syntax-colored diffs via Shiki
- **Quick navigation** - Keyboard shortcuts for fast access
- **Status footer** - Shows cwd, VCS state, model, context usage, and session cost

## Commands

### `/symbols [query]`

Browse code symbols (functions, classes, methods) with source preview. Enter inserts `path:line` reference, `Ctrl+I` inserts just the symbol name.

![Symbols](../../../screenshots/symbols.png)

| Key      | Action             |
| -------- | ------------------ |
| `↑/↓`    | Navigate           |
| `Ctrl+/` | Cycle type filter  |
| `Enter`  | Insert path:line   |
| `Ctrl+E` | Open in editor     |
| `Ctrl+T` | Show callers       |
| `Ctrl+I` | Insert symbol name |
| `Ctrl+J` | Show callees       |
| `Ctrl+K` | Show schema        |
| `Ctrl+Y` | Show types         |
| `Esc`    | Exit               |

### `/bookmarks`

Browse bookmarks in `name@remote` format (`name@` for local bookmarks).

![Bookmarks](../../../screenshots/bookmarks.png)

| Key      | Action                   |
| -------- | ------------------------ |
| `↑/↓`    | Navigate                 |
| `Ctrl+/` | Cycle filter mode        |
| `Ctrl+N` | New change from bookmark |
| `Ctrl+D` | Forget bookmark          |
| `Ctrl+G` | Git fetch                |
| `Ctrl+P` | Git push bookmark        |
| `Ctrl+I` | Insert bookmark name     |
| `Esc`    | Exit                     |

### `/changes`

Browse all mutable jujutsu changes with file/diff preview.

![Changes](../../../screenshots/changes.png)

**Changes pane:**

| Key      | Action                                         |
| -------- | ---------------------------------------------- |
| `Tab`    | Switch focus                                   |
| `↑/↓`    | Navigate                                       |
| `Ctrl+/` | Cycle revision filter                          |
| `Space`  | Toggle selected change                         |
| `n`      | Create new change after selected change        |
| `e`      | Edit change                                    |
| `r`      | Revert change                                  |
| `d`      | Describe selected changes (or focused change)  |
| `s`      | Split change                                   |
| `f`      | Fixup (squash into parent)                     |
| `Ctrl+M` | Enter move mode (`↑/↓` move, `Enter` apply)    |
| `Ctrl+I` | Insert change ID                               |
| `b`      | Set bookmark on change (picker + create)       |
| `Ctrl+P` | Push all bookmarks pointing to selected change |
| `Ctrl+D` | Drop change                                    |

**Files pane:**

| Key               | Action                  |
| ----------------- | ----------------------- |
| `Tab`             | Switch focus            |
| `↑/↓`             | Navigate                |
| `e`               | Open file in editor     |
| `o`               | Open file with xdg-open |
| `d`               | Discard file changes    |
| `Ctrl+T`          | Inspect file symbols    |
| `Ctrl+I`          | Insert file path        |
| `Ctrl+D`          | Show file dependencies  |
| `Ctrl+U`          | Show file used-by       |
| `Shift+PgUp/PgDn` | Scroll diff             |
| `Esc`             | Exit                    |

**Move mode** (`Ctrl+M`): reorder changes interactively — `↑/↓` move the target, `Enter` applies, `Esc` cancels.

![Move Mode](../../../screenshots/move-mode.png)

**Bookmark prompt** (`b`): set a bookmark on the selected change — type to filter existing bookmarks or enter a new name to create one.

![Bookmark Prompt](../../../screenshots/bookmark-prompt.png)

### `/oplog`

Browse jujutsu operation log with restore and undo capability.

![Op Log](../../../screenshots/oplog.png)

| Key   | Action               |
| ----- | -------------------- |
| `↑/↓` | Navigate             |
| `r`   | Restore to operation |
| `u`   | Undo last operation  |
| `Esc` | Exit                 |

### Symbol References (from `/symbols`)

From the symbols picker, press action keys to open a split-panel overlay showing callers, callees, types, schema, or file dependencies for any symbol. Uses `cm` (Codemapper) for AST-level code analysis.

![Symbol References](../../../screenshots/symbol-references.png)

| Key      | Action                             |
| -------- | ---------------------------------- |
| `Ctrl+T` | Show callers of focused symbol     |
| `Ctrl+J` | Show callees of focused symbol     |
| `Ctrl+K` | Show schema of focused symbol      |
| `Ctrl+Y` | Show types used by focused symbol  |
| `Ctrl+E` | Open file in editor                |
| `↑/↓`    | Navigate                           |
| `PgUp`   | Scroll                             |
| `Enter`  | Select / drill into sub-references |
| `Esc`    | Exit                               |

### `/pull-requests`

Browse GitHub pull requests with diff preview. Uses the `gh` CLI for GitHub API access.

![Pull Requests](../../../screenshots/pull-requests.png)

| Key      | Action                                     |
| -------- | ------------------------------------------ |
| `↑/↓`    | Navigate                                   |
| `Enter`  | Select PR                                  |
| `Ctrl+O` | Open PR in browser                         |
| `Ctrl+C` | Checkout PR branch                         |
| `Ctrl+A` | Approve PR                                 |
| `Ctrl+M` | Merge PR (squash)                          |
| `Ctrl+S` | Cycle filter (open/closed/merged/all)      |
| `Ctrl+I` | Insert PR reference                        |
| `Type`   | Filter by title, author, branch, or number |
| `Esc`    | Exit                                       |

**Filters** (cycle with `Ctrl+S`):

- Open - open pull requests (default)
- Closed - closed pull requests
- Merged - merged pull requests
- All - all pull requests

## Keyboard Shortcuts

| Shortcut | Action                 |
| -------- | ---------------------- |
| `Ctrl+B` | Open bookmarks browser |
| `Ctrl+K` | Open changes           |
| `Ctrl+O` | Open operation log     |
| `Ctrl+G` | Open pull requests     |

## Status Footer

The extension provides a rich status footer displaying:

| Section               | Description                                   |
| --------------------- | --------------------------------------------- |
| **Working directory** | Current directory (shortened with `~`)        |
| **VCS state**         | Jujutsu change ID and bookmark, or git branch |
| **Session name**      | Current session identifier                    |
| **Model**             | Active model ID and thinking level            |
| **Session cost**      | Total cost for the current session            |
| **Context usage**     | Percentage of context window used             |

## Dependencies

- `jj` - Jujutsu version control
- `gh` - GitHub CLI for pull requests
- `cm` - Codemapper for symbol indexing
- `$EDITOR` — external editor for opening files

## Syntax Highlighting

All syntax highlighting is performed using **Shiki**, providing consistent, theme-aware code previews across all components including:

- Symbol source previews
- Diff rendering with syntax-colored additions/deletions
- Pretty `read`/`ls`/`find`/`grep` tool rendering
