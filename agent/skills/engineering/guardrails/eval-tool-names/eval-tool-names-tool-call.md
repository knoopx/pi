---
name: eval-tool-names-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `*-repl` tool names in `bash` and names the `*-eval` tools for inline code evaluation. Use when guarding inline eval tool usage."
keywords: [nu-repl, duckdb-repl, bun-repl, python-repl, eval, guardrails, hook, tool_call]
category: Guardrails
subcategory: EvalTools
related: [nu-eval, duckdb-eval, bun-eval, python-eval]
---
Blocks the `*-repl` tool names in `bash` tool calls — `nu-repl`, `duckdb-repl`, `bun-repl`, `python-repl`. When a `bash` command re-invokes a pi tool by shell name (`nu-repl`, `duckdb-repl`, `bun-repl`, `python-repl`), the call is blocked with a correction naming the registered `*-eval` tool (`nu-eval`, `duckdb-eval`, `bun-eval`, `python-eval`); clean `bash` commands pass through silently.
