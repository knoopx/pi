---
name: turn-stats-agent-start
type: hook
event: agent_start
command: ./turn-stats.nu agent_start
description: "turn-stats: stateless agent_start handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- agent_start
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-agent-end
---
Stateless turn-stats handler registered for agent_start; emits nothing on this event (no-op, fail-open).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
