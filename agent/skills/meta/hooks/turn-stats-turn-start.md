---
name: turn-stats-turn-start
type: hook
event: turn_start
command: ./turn-stats.nu turn_start
description: "turn-stats: stateless turn_start handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- turn_start
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-turn-end
---
Stateless turn-stats handler registered for turn_start; emits nothing on this event (no-op, fail-open).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
