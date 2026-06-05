---
name: snapcompact-session-before-compact
type: hook
event: session_before_compact
timeout: 60000
command: ./snapcompact-session-before-compact.nu
description: "Serializes the messages-to-summarize transcript into a snapcompact corpus — ¶user: / ¶think: / ¶ai: / ¶call: sections, tool calls rendered as name(args)//intent with their dimmed, capped results merged in, useless results skipped — then rasterizes it into snapcompact pixel-font PNG frames and returns them in the compaction result. Fail-open: emits cancel:false on any error."
keywords: [snapcompact, compaction, session_before_compact, hook, rasterize, bitmap]
category: Orchestration
subcategory: Compaction
related:
  - snapcompact-context
---
Hook that intercepts the session_before_compact event and serializes the messages-to-summarize transcript into a snapcompact corpus — `¶user:` sections for user text, `¶think:` sections for assistant thinking, `¶ai:` sections for assistant text, and `¶call:` sections that render each tool call as `name(args)//intent` (key=value JSON arguments with the intent field excluded and whitespace collapsed) with the paired tool result merged into the same `¶call:` block — dimmed (zero-width dim-ink toggles) and capped (head/tail truncation); useless results are skipped and orphan results (whose call was archived outside the window) are rendered standalone. Inline base64 data URLs are collapsed to a `[data URL omitted: <mime>]` placeholder (documented deviation: the base64 char count is dropped). The corpus is rasterized via the snapcompact binary into pixel-font PNG frames, and the frames are returned in the compaction result's `details.snapcompact` field. The scripting bridge's session_before_compact combiner forwards the compaction result to pi, which persists it as a `CompactionEntry` (fromExtension, with `details`); the `snapcompact-context` hook re-injects the stored frames on the next `context` event. Fail-open: any rasterization failure (binary missing/failed, empty output, no messages) yields `cancel: false`, and pi falls back to its default LLM compaction.
