---
name: pypi-search-packages
type: tool
command: ./pypi-search-packages.nu
description: >-
  Looks up a Python package on PyPI by exact name and returns name, version, and
  summary. Use when checking if a specific package exists or finding its current
  version.
category: Research
subcategory: pypi
parameters:
  query:
    type: string
    description: Exact package name to look up
keywords: pypi, python, packages, search
related:
  - pypi-fetch
  - python-eval

---
Look up a Python package on PyPI via the JSON API. Returns metadata for the exact package name.

## Usage

`pypi-search-packages(query="requests")`
`pypi-search-packages(query="fastapi")`

## Output

Markdown table columns: `name`, `version`, `summary`

## Rules

- The lookup is by exact package name; unknown names come back as an error result, not tool failures
- Output is a markdown table