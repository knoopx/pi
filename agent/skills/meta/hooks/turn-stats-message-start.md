---
name: turn-stats-message-start
type: hook
event: message_start
command: ./turn-stats.nu message_start
description: "turn-stats: stateless message_start handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- message_start
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-message-end
---
Stateless turn-stats handler registered for message_start; emits nothing on this event (no-op, fail-open).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
