---
name: resolved-home-paths-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `write` and `edit` tool calls whose content carries a hardcoded absolute path to the user's home directory; on a hit the call is blocked with a correction naming the `$HOME` reference form. Use when guarding content writes against home-path hardcoding."
keywords: [resolved-home-paths, guardrails, hook, tool_call, home-path]
category: Guardrails
subcategory: Paths
related:
  - protect-paths-tool-call
---
The `resolved-home-paths` guardrail blocks `write` and `edit` tool calls whose text content contains the absolute home directory path. Commands and file operations that reach into the user's home directory via resolved absolute paths are blocked; `~` or `$HOME` references, and other users' homes, pass untouched. When a rule hits, the block reason quotes the first offending line and names the correct form — a relative path or a `$HOME` reference. Use it to stop absolute home paths leaking into files through write/edit content.
