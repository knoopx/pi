---
name: turn-stats-session-shutdown
type: hook
event: session_shutdown
command: ./turn-stats.nu session_shutdown
description: "turn-stats: stateless session_shutdown handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- session_shutdown
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-session-start
---
Stateless turn-stats handler registered for session_shutdown; emits nothing on this event (no-op, fail-open).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
