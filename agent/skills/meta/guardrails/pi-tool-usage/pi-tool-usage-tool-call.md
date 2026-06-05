---
name: pi-tool-usage-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks bash invocations of built-in pi tool names and recursive root `grep` scans; on a hit the call is blocked with a correction naming the registered tool to invoke. Use when guarding bash against misused built-in tools."
keywords: [grep, duckdb-repl, nu-repl, python-repl, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - permission-gate-tool-call
---
The `pi-tool-usage` guardrail blocks `bash` invocations of built-in pi tool names and recursive root `grep` scans in `bash` tool calls. It guards any `bash` command that either re-runs a pi tool as a shell command (for example a `duckdb-repl`, `python-repl`, or `nu-repl` invocation, or a search tool such as `duckduckgo-search` or `gh-search-code`) or sweeps a filesystem root with a recursive `grep`. When a rule hits, the block reason names the correct tool or command to use instead — the matching built-in tool for the first case, or the built-in `grep` tool scoped to a specific project path for the second. Use it to keep built-in tools on their native tool interface and to keep searches scoped to a known path instead of the filesystem root.