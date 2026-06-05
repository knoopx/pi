---
name: code-duplicates
type: tool
command: ./code-duplicates.nu
description: "Detects duplicate/similar code blocks in a project directory via fallow, returning findings as structured JSON. Use when finding extraction opportunities or reducing code duplication."
category: Engineering
subcategory: Code Analysis
keywords: fallow, duplicates, similar code, dupes, code smell
related:
  - code-complexity
  - code-dead-code
parameters:
  path:
    type: string
    required: true
    description: Project directory to scan for duplicate code.
---
`code-duplicates(path=".")` runs fallow's duplicate-detection and returns near-identical or similar code blocks as structured JSON.

Use during a refactor to spot copy-pasted logic worth extracting into a shared function.
