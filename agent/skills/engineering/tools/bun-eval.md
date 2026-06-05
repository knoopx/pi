---
name: bun-eval
type: tool
command: ./bun-eval.nu

description: Evaluate JavaScript or TypeScript code inline. Use for quick JS/TS computation, expression checks, and one-shot script runs without writing a file.
category: Engineering
subcategory: TypeScript
keywords: bun, typescript, javascript, eval
related: package-manager-tool-call
parameters:
  command:
    type: string
    required: true
    description: JavaScript or TypeScript code to evaluate.
---
**Evaluate JavaScript or TypeScript code.**

Evaluates JavaScript or TypeScript code and returns the output. Use for quick JS/TS computation, expression checks, and one-shot script runs without writing a file.

**Parameters:**
- `command` (required) — JavaScript or TypeScript code to evaluate

**Examples:**
`bun-eval(command="console.log(1+1)")` evaluates a JS expression and prints the result. `bun-eval(command="const x = 5; x * 2")` runs multi-statement code and returns the last expression's value.

**Output:** the text the code prints. Returns `(no output)` when the code prints nothing; a failure note is appended when the code does not run to completion.