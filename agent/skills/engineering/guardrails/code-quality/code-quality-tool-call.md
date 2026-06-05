---
name: code-quality-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `write` and `edit` calls on TypeScript sources; on a hit the call is blocked with a correction naming the quality issue. Use when guarding file content writes."
keywords: [code-quality, linting, typescript, lock-files, guardrails, hook, tool_call]
category: Guardrails
subcategory: Content
related:
  - test-runner-tool-call
---
Blocks code-quality violations in `write` and `edit` tool calls. Guards `write` and `edit` calls on TypeScript sources; inspects the file content and target path for lint suppressions, lock-file edits, skipped tests, and type-unsafe file extensions. When a rule hits, the block reason names the concrete fix — resolve the lint issue, edit the package manifest, or use a `.ts` extension. Protects code quality from suppressions, auto-generated lock files from manual edits, and type-safety from new JavaScript files in directories that already use TypeScript (the `.js` gate only fires when a `.ts` or `.tsx` file exists in the target's parent directory, so pure-JS demo directories like `retro/` stay unblocked). Example: a `write` call adding an `// eslint-disable-next-line` comment is blocked with the correction to resolve the lint issue instead of suppressing it.
