---
name: session-list
type: tool
command: ./session-list.nu
description: >-
  Lists pi session JSONL files (newest first) with their opening task. Use to
  see recent sessions and what each one was about.
category: Meta
subcategory: session-logs
parameters:
  limit:
    type: number
    required: false
    description: Maximum number of sessions to list, newest first (default 25)
  offset:
    type: number
    required: false
    description: Skip the first N sessions (newest first) before applying limit (default 0)
  sessions:
    type: string
    required: false
    description: >-
      Comma-separated glob paths to restrict session files; empty uses the
      default tree ~/.pi/agent/sessions/*/*.jsonl
keywords: session, listing, jsonl, recent
related: stashed-sessions
---
**List recent sessions with their opening task.**

`session-list` scans the session files (JSONL under each project-slug
directory in `~/.pi/agent/sessions/`), sorts them by start time (newest
first), and renders a plain-text list (wrapped in a markdown code fence)
showing each session's opening task.

**Parameters:**
- `limit` — maximum sessions to list (default 25)
- `offset` — skip the first N sessions (newest first) before applying limit (default 0)
- `sessions` — comma-separated glob paths to restrict session files
  (leading `~` expands to `$HOME`); empty = default

**Output:** a plain-text list in `content[0].text`, wrapped in a markdown code
fence (``` block). One line per session, shaped as
`<id> · <msg> · <time ago>` — segments joined by ` · `, empty segments
dropped:

- `<id>` — 8-char session id (e.g. `01a091de`).
- `<msg>` — first user message, truncated to 60 chars, no quotes.
- `<time ago>` — relative time (e.g. `13m ago`).

`details` carries `{status:"ok", main_count, limit}`.

**Examples:**
```
session-list()
session-list(limit=5)
session-list(sessions="~/.pi/agent/sessions/--home-knoopx--/*.jsonl", limit=10)
```