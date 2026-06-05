---
name: nushell-tool-call
type: hook
event: tool_call
command: ./hook.nu
timeout: 15000
description: "Guards `nu-eval` calls that mix non-idiomatic Nushell constructs into Nushell code; on a hit the call is blocked with a correction naming the correct idiom. Use when guarding `nu-eval` tool calls."
keywords: [nu, nushell, nu-eval, guardrails, hook, tool_call]
category: Guardrails
subcategory: Nushell
related:
  - nu-eval
---
Guards `nu-eval` calls that mix non-idiomatic Nushell constructs into Nushell code — bash-style, Python-style, or shell-ism syntax in the command text. On a hit the call is blocked with a correction naming the correct Nushell idiom to use instead. Protects against shell idioms leaking into Nushell code — wrong flags, nonexistent commands, environment variable syntax, and operator forms that have no Nushell equivalent.