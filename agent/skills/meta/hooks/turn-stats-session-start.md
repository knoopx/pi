---
name: turn-stats-session-start
type: hook
event: [session_start, session_compact]
command: ./turn-stats.nu session_start
description: "turn-stats: stateless session_start handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- session_start
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-session-shutdown
---
Stateless turn-stats handler registered for session_start; emits nothing on this event (no-op, fail-open).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
