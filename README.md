# kPI

Personal [Pi Coding Agent](https://buildwithpi.ai/) configuration — extensions, skills, and shared tooling.

https://github.com/user-attachments/assets/93b0e756-1f33-4c60-b773-95d3a85ddaed

## Layout

| Path                | Contents                                                           |
| ------------------- | ------------------------------------------------------------------ |
| `agent/extensions/` | TypeScript extensions, auto-loaded by Pi                           |
| `agent/skills/`     | Nushell skills (Markdown + `.nu` scripts), run by scripting-bridge |
| `agent/shared/`     | Shared TypeScript helpers (lint configs, test doubles, matching)   |
| `screenshots/`      | Screenshot assets                                                  |

## Extensions

### ide

Terminal IDE overlays for code browsing, Codemapper analysis, jujutsu workflows, and GitHub pull requests — split panels, fuzzy pickers, and Shiki syntax highlighting throughout. Full docs and key maps: [agent/extensions/ide/README.md](agent/extensions/ide/README.md).

| Command            | Description                                                                                                              |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------ |
| `/symbols [query]` | Browse symbols with source preview; `Ctrl+T`/`Ctrl+J`/`Ctrl+Y`/`Ctrl+K` open callers/callees/types/schema via Codemapper |
| `/bookmarks`       | Browse `name@remote` bookmarks — create changes from them, forget, fetch, push                                           |
| `/changes`         | Browse mutable jujutsu changes with diff preview — split, fixup, describe, move mode, bookmark, drop                     |
| `/oplog`           | Browse the jujutsu operation log with restore/undo                                                                       |
| `/pull-requests`   | Browse GitHub PRs (via `gh`) with diff preview — checkout, approve, merge                                                |

Global shortcuts: `Ctrl+B` bookmarks · `Ctrl+K` changes · `Ctrl+O` operation log · `Ctrl+G` pull requests.

The extension also re-registers the built-in `read`, `ls`, `find`, and `grep` tools with Shiki-highlighted call/result rendering, and draws a status footer with cwd, VCS state (jujutsu change/bookmark), session name, model + thinking level, session cost, and context-window usage.

![Changes](screenshots/changes.png)

### ask-user

Interactive question UI powering the `ask-user` tool: single/multi-select and freeform questions rendered as a bordered TUI overlay, with an optional Telegram-forwarding channel — first answer wins.

### reverse-history-search

`Ctrl+R` fuzzy search across user messages and bash commands from all sessions. Commands insert with a `!` prefix; results are deduplicated and sorted by recency.

![Reverse history search](screenshots/reverse-history-search.png)

### scripting-bridge

Runs the skills tree as Pi functionality — no TypeScript, no build step. A skill is a Markdown file with YAML frontmatter next to an executable Nushell script; the `type:` field decides what it registers as:

| `type:`   | Registers as                                                          |
| --------- | --------------------------------------------------------------------- |
| `tool`    | A model-callable tool                                                 |
| `hook`    | A handler for a Pi event (`tool_call`, `tool_result`, `context`, ...) |
| `command` | A slash command — optionally with a keyboard shortcut and item picker |

One recursive walk registers everything; the skills root is watched for live reload, so editing a skill file takes effect immediately. Full contract (I/O payloads, event semantics, directives, picker config): [agent/extensions/scripting-bridge/README.md](agent/extensions/scripting-bridge/README.md).

## Skills

`agent/skills/` holds Nushell skills in two trees, registered by scripting-bridge:

- **engineering** — inline code evaluation, code health and analysis, package registry lookups, jujutsu tooling, guardrails, and post-edit formatting/linting hooks.
- **meta** — project and session pickers, guardrails, session telemetry, and web/search/notification tooling.

Shared Nushell libraries live in `agent/skills/lib/` and per-tree `lib/` directories.

## Credits

- https://github.com/kaofelix/pi-watch/
- https://github.com/mitsuhiko/agent-stuff/
- https://github.com/tmustier/pi-extensions/
- https://github.com/laulauland/dotfiles/
- https://github.com/aliou/pi-extensions
- https://github.com/w-winter/dot314/
