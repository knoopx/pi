---
name: nu-eval
type: tool
command: ./nu-eval.nu

description: Evaluate nushell code inline. Use for data-shaped computations, structured pipelines, and quick file system queries.
category: Engineering
subcategory: Nushell
keywords: nushell, nu, eval
related: nushell-tool-call
parameters:
  command:
    type: string
    required: true
    description: Nushell code to evaluate.
---
**Evaluate nushell code.**

Evaluates nushell code and returns the output. Use for data-shaped computations, structured pipelines (list/record/table math), and quick `ls | ...`-style file system queries.

**Parameters:**
- `command` (required) — nushell code to evaluate

**Examples:**
`nu-eval(command="[1 2 3] | math sum")` runs a nushell pipeline. `nu-eval(command="ls ~/.pi/agent/skills | length")` runs a file system query.

**Output:** the text the code prints. Returns `(no output)` when the code prints nothing; a failure note is appended when the code does not run to completion.