---
name: turn-stats-turn-end
type: hook
event: turn_end
command: ./turn-stats.nu turn_end
description: "turn-stats: stateless turn_end handler (JSONL/payload-derived, no state file)"
keywords:
- turn-stats
- turn_end
- telemetry
- scripting-bridge
- pi
- hook
category: Engineering
subcategory: Pi
related:
  - turn-stats-turn-start
---
Fires on every turn_end; emits the per-turn stats line via the bridge notify directive, derived statelessly from the session JSONL (turn-level sums: output tokens and cost summed over the turn's assistant messages, duration = turn wall-clock, tok/s = turn-sum tokens ÷ wall-clock, a lower bound).

No state file is kept; every value is derived at emission time from the hook stdin payload and the session JSONL transcript, so the handler is fully stateless and fail-open (always exits 0).
