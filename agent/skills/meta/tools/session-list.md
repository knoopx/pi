---
name: session-list
type: tool
command: ./session-list.nu
description: >-
  Lists pi MAIN session JSONL files (newest first) with their opening task and
  recursive subdelegation tree. Use to see recent sessions, their purpose, and
  the delegation graph they spawned.
category: Meta
subcategory: session-logs
parameters:
  limit:
    type: number
    required: false
    description: Maximum number of MAIN sessions to list, newest first (default 25)
  offset:
    type: number
    required: false
    description: Skip the first N MAIN sessions (newest first) before applying limit (default 0)
  sessions:
    type: string
    required: false
    description: >-
      Comma-separated glob paths to restrict MAIN session files; empty uses the
      default tree ~/.pi/agent/sessions/*/*.jsonl
keywords: session, listing, main, subagent, delegation, tree, jsonl, recent
related: stashed-sessions
---
**List recent MAIN sessions with their subdelegation tree.**

`session-list` scans the MAIN session files (top-level JSONL under each
project-slug directory in `~/.pi/agent/sessions/`), sorts them by start time
(newest first), and renders a plain-text tree (wrapped in a markdown code
fence) showing each session's opening task and its recursive subagent
delegation graph.

**Parameters:**
- `limit` — maximum MAIN sessions to list (default 25)
- `offset` — skip the first N MAIN sessions (newest first) before applying limit (default 0)
- `sessions` — comma-separated glob paths to restrict MAIN session files
  (leading `~` expands to `$HOME`); empty = default

**Output:** a plain-text list in `content[0].text`, wrapped in a markdown code
fence (``` block). One line per MAIN session and subagent, shaped as
`<id> · <agent> · <msg> · <time ago>` — segments joined by ` · `, empty
segments dropped, nested rows carry the tree-connector prefix and nest 2 spaces
per level:

- `<id>` — 8-char session id (e.g. `01a091de`); nested rows carry a
  tree-connector prefix (`├──`/`└──`, with `│` rails) and 2-space nesting per level.
- `<agent>` — delegation agent name (subagent rows); omitted for MAIN rows.
- `<msg>` — first user message, truncated to 60 chars, no quotes.
- `<time ago>` — relative time (e.g. `13m ago`).

The subdelegation tree is expanded fully (no depth cap). `details` carries `{status:"ok", main_count, total_nodes, limit}`.

**Examples:**
```
session-list()
session-list(limit=5)
session-list(sessions="~/.pi/agent/sessions/--home-knoopx--/*.jsonl", limit=10)
```
