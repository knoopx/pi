---
name: python-eval
type: tool
command: ./python-eval.nu

description: Evaluate Python code inline. Use for quick computation, JSON/CSV manipulation, and one-shot script runs without writing a file.
category: Engineering
subcategory: Python
keywords: python, eval
related: uv-tool-call
parameters:
  command:
    type: string
    required: true
    description: Python code to evaluate.
---
**Evaluate Python code.**

Evaluates Python code and returns the output. Use for quick Python computation, JSON/CSV manipulation, and one-shot script runs without writing a file.

**Parameters:**
- `command` (required) — Python code to evaluate

**Examples:**
`python-eval(command="print(1+1)")` runs a quick computation. `python-eval(command="import json; print(json.dumps({'a': 1}))")` manipulates JSON in one shot.

**Output:** the text the code prints. Returns `(no output)` when the code prints nothing; a failure note is appended when the code does not run to completion.