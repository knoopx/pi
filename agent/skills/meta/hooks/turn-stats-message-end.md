---
name: turn-stats-message-end
type: hook
event: message_end
command: ./turn-stats.nu message_end
description: "turn-stats: stateless message_end handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- message_end
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-message-start
---
Stateless turn-stats handler registered for message_end; emits nothing on this event (no-op, fail-open).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
