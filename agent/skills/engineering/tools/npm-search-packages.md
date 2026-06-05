---
name: npm-search-packages
type: tool
command: ./npm-search-packages.nu
description: >-
  Searches the npm registry for packages by query and returns package listings.
  Use when discovering packages for a task or checking availability before
  installation.
category: Research
subcategory: npm
parameters:
  query:
    type: string
    description: Search query string
keywords: npm, packages, search, node, registry
related:
  - npm-fetch

---
Search the npm registry for packages via the official search API.

## Usage

`npm-search-packages(query="express")`
`npm-search-packages(query="zustand")`

## Output

Markdown table columns: `rank`, `name`, `version`, `description`, `author`

## Rules

- Cap results at 100
- Output is a markdown table
- Errors come back as result text, not tool failures