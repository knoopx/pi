---
name: code-symbol-inspect
type: tool
command: ./code-symbol-inspect.nu
description: "Inspects a file or module with codemapper, returning its structure, exports, imports, and internal symbols as compact ai-format text. Use when understanding a file's API surface before making changes."
category: Engineering
subcategory: Code Analysis
keywords: codemapper, cm, inspect, file, module, structure, symbols
related:
  - code-symbol-query
  - code-symbol-references
parameters:
  path:
    type: string
    required: true
    description: File or module path to inspect (relative to the project root).
  root:
    type: string
    required: false
    description: "Project root directory to run in (default: current working directory)."
---
`code-symbol-inspect(path="src/main.ts", root=".")` inspects a file or module with codemapper and returns its structure, exports, imports, and internal symbols as compact text.

Use to get a structural overview of a file before reading it in full.
