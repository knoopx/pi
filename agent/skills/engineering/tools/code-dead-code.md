---
name: code-dead-code
type: tool
command: ./code-dead-code.nu
description: "Detects dead/unused code in a project directory via fallow, returning findings as structured JSON. Use before deleting code, refactoring, or reducing bundle size."
category: Engineering
subcategory: Code Analysis
keywords: fallow, dead code, unused, references, dead-code
related:
  - code-complexity
  - code-duplicates
parameters:
  path:
    type: string
    required: true
    description: Project directory to scan for dead code.
---
`code-dead-code(path=".")` runs fallow's dead-code detection and returns unused symbols, unreferenced exports, and dead files as structured JSON.

Use before a cleanup pass or refactor to find and remove unused code safely.
