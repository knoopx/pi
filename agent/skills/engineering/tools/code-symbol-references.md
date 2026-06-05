---
name: code-symbol-references
type: tool
command: ./code-symbol-references.nu
description: "Runs codemapper callers and callees for a symbol, returning both reverse and forward dependencies as compact ai-format text. Use when understanding what depends on a function before modifying or deleting it."
category: Engineering
subcategory: Code Analysis
keywords: codemapper, cm, callers, callees, references, symbol, call graph
related:
  - code-symbol-query
  - code-symbol-inspect
parameters:
  symbol:
    type: string
    required: true
    description: Symbol name to look up callers and callees for.
  path:
    type: string
    required: false
    description: "Project directory to run in (default: current working directory)."
---
`code-symbol-references(symbol="myFunc", path=".")` runs codemapper callers and callees for a symbol and returns both reverse (who calls it) and forward (what it calls) dependencies as compact text.

Use to understand a symbol's dependency graph before refactoring or to assess the blast radius of a change.
