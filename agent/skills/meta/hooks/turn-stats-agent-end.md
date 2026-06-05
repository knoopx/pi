---
name: turn-stats-agent-end
type: hook
event: agent_end
command: ./turn-stats.nu agent_end
description: "turn-stats: stateless agent_end handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- agent_end
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-agent-start
---
Fires on agent_end; emits the end-of-run aggregate line (turn count, token totals, duration, cost) via the bridge notify directive, derived from payload messages + the session JSONL.

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
