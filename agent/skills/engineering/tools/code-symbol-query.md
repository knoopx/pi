---
name: code-symbol-query
type: tool
command: ./code-symbol-query.nu
description: "Queries codemapper for symbols matching a name or pattern, returning matching functions, classes, and methods with optional body display. Use when finding where a symbol is defined or locating implementations across a codebase."
category: Engineering
subcategory: Code Analysis
keywords: codemapper, cm, query, symbol, search, functions, classes
related:
  - code-symbol-references
  - code-symbol-inspect
parameters:
  symbol:
    type: string
    required: true
    description: Symbol name or fuzzy pattern to search for.
  path:
    type: string
    required: false
    description: "Project directory to run in (default: current working directory)."
  show_body:
    type: boolean
    required: false
    default: false
    description: Include actual code bodies in the results.
---
`code-symbol-query(symbol="handler", path=".", show_body=false)` queries codemapper for matching functions, classes, and methods, optionally including their code bodies.

Use to locate symbol definitions across a codebase without grepping.
