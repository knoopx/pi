---
name: crates-io-search
type: tool
command: ./crates-io-search.nu
description: >-
  Searches crates.io for Rust packages and returns name, version, description,
  and downloads. Use when discovering Rust crate availability or checking API
  compatibility before adding a dependency.
category: Research
subcategory: rust-packages
parameters:
  query:
    type: string
    description: Search query string
  limit:
    type: number
    required: false
    description: Max results
    default: 10
  offset:
    type: number
    required: false
    description: "Skip the first N results via the API page param (default: 0)"
    default: 0
keywords: crates, rust, packages, search
related:
  - pypi-search-packages
  - npm-search-packages

---
Search crates.io for Rust packages.

## Usage

`crates-io-search(query="tokio")`
`crates-io-search(query="serde", limit=10)`

## Output

Markdown table columns: `rank`, `name`, `description`, `downloads`, `recent_downloads`, `version`, `homepage`, `repository`, `created_at`, `updated_at`

## Rules

- Output is a markdown table