---
name: code-complexity
type: tool
command: ./code-complexity.nu
description: "Runs fallow health analysis on a project directory and returns a markdown table of function complexity findings (file:line:col, symbol, cyclomatic complexity) for all functions exceeding the thresholds. Use when locating high-complexity functions that need refactoring."
category: Engineering
subcategory: Code Analysis
keywords: fallow, complexity, health, hotspots, cyclomatic, code quality
related:
  - code-dead-code
  - code-duplicates
  - code-symbol-references
parameters:
  path:
    type: string
    required: true
    description: Project directory to analyze (e.g. "." or a path).
---
`code-complexity(path=".")` runs fallow's health analysis (complexity section) and returns a markdown table of complexity findings — one row per function exceeding the complexity thresholds, with columns `path` (as `file:line:col`), `symbol` (function name), and `complexity` (cyclomatic). All findings are shown, unclipped.

Use before refactoring to locate the high-complexity functions.
