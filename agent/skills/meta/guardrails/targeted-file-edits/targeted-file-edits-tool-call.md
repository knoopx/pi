---
name: targeted-file-edits-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks sed-pipeline bulk edits in `bash`; on a hit the call is blocked with a correction naming the `edit` tool for targeted per-file changes. Use when guarding file editing."
keywords: [sed, edit, pipelines, find-exec, grep-xargs, guardrails, hook, tool_call]
category: Guardrails
subcategory: Edits
related:
  - protect-paths-tool-call
---
Blocks sed-based bulk edit pipelines in `bash` tool calls: `find … -exec sed -i` and `grep -rl … | xargs sed -i` shapes. It guards `bash` commands that script a file edit; on a hit the call is blocked with a correction naming the `edit` tool — read the file, then apply targeted changes with exact `oldText`/`newText` replacements.
