---
name: snapcompact-context
type: hook
event: context
command: ./snapcompact-context.nu
description: "Injects the last stored snapcompact frames (CompactionEntry.details.snapcompact) into the context message stream as a user message with image blocks. No-op when no frames are stored."
keywords: [snapcompact, context, hook, inject, bitmap]
category: Orchestration
subcategory: Compaction
related:
  - snapcompact-session-before-compact
---
Active frame injector for the `context` event (fires before each LLM call). pi's `buildSessionContext` only converts a `CompactionEntry.summary` into a summary message — `details` is documented as "extension-specific metadata (not sent to LLM)" and is never read by pi — so re-injection is done by this hook, not by the pi runtime.

Behavior: locate the session journal via `context.sessionManager.sessionFile`, scan it for the latest `compaction` entry carrying `details.snapcompact.frames` (base64 PNG pixel-font frames produced by `snapcompact-session-before-compact`), and prepend a user message containing a text label plus one `image` content block per frame. When the session file is unavailable, no frames are stored, or the event carries no messages, the hook passes the messages through unmodified (empty result).
