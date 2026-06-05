---
name: nushell-invocation-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `bash` commands that run Nushell scripts without a shebang or executable bit; on a hit the call is blocked with a correction naming the correct forms (add a shebang, make the script executable)."
keywords: [nu, nushell, shebang, nu-eval, guardrails, hook, tool_call]
category: Guardrails
subcategory: Nushell
related: [nu-eval]
---
Guards `bash` commands that run Nushell scripts without a shebang or executable bit — `nu -c <code>` and `nu <file>.nu` invocations, including path-prefixed and separator-wrapped forms. On a hit the call is blocked with a correction naming the correct forms (add a shebang, make the script executable), or use the `nu-eval` tool for inline evaluation. Rule set: `rules.yaml` (same directory).
