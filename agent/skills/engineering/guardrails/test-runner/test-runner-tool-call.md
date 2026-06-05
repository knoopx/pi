---
name: test-runner-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `bash` commands that start long-running or interactive processes (test runners, dev servers); on a hit the call is blocked with a correction naming the right non-blocking form. Use when guarding test and type-check command usage."
keywords: [bun, deno, vitest, tsc, test-runner, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - code-quality-tool-call
---
The `test-runner` guardrail blocks interactive and dev-mode test and type-check commands in `bash` tool calls. It guards any `bash` command that starts a long-running or interactive process — a watch-mode test or type-check runner, an interactive REPL, or a dev-mode build. When a rule hits, the block reason names the correct one-shot alternative (such as `bun run build` or `tsc --noEmit`) or how to run the watch command detached in a tmux session. The non-interactive forms, such as `vitest run` and `bun vitest run`, pass through unblocked. Use it to keep one-shot test and type-check runs from hanging the shell in watch or REPL mode. The full rule set lives in `rules.yaml` in the same directory.