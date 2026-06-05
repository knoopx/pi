---
name: uv-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Blocks `uv pip uninstall -y` and bare python/pip invocations in `bash` and names the correct `uv` form. Use when guarding uv, python, and pip usage."
keywords: [uv, python, pip, guardrails, hook, tool_call]
category: Guardrails
subcategory: Bash
related:
  - python-eval
---
The `uv` guardrail blocks `uv pip uninstall -y` and bare interpreter invocations in `bash` tool calls. It inspects any `bash` command that calls `python`, `python3`, `pip`, or `pip3` directly, or that runs `uv pip uninstall` with the `-y` flag. On a hit the call is blocked with a correction naming the `uv` alternative — `uv run --with <dependency> <script.py>` for running a script or the `python-eval` tool for inline evaluation — and notes that `uv pip uninstall` is already non-interactive by default, so the `-y` flag is dropped. Use it to keep Python and package work on the managed `uv` workflow rather than raw interpreter and `pip` calls.