---
name: pypi-fetch
type: tool
command: ./pypi-fetch.nu
description: >-
  Fetches full PyPI project details (versions, classifiers, downloads, wheels)
  from the PyPI JSON API. Use when inspecting package availability, version
  constraints, or dependency metadata.
category: Research
subcategory: pypi
parameters:
  source:
    type: string
    required: true
    description: PyPI project URL (https://pypi.org/project/<name>/) or bare project name
keywords: pypi, python, package, versions, classifiers, downloads, fetch
related: pypi-search-packages, npm-fetch, web-curator

---
Fetch full PyPI project details (versions, classifiers, downloads, wheels)
from the PyPI JSON API, plus 30-day download counts from pypistats.org.

## Usage

`pypi-fetch(source="https://pypi.org/project/requests/")`
`pypi-fetch(source="requests")`
`pypi-fetch(source="fastapi")`

## Output

Markdown table. Single `kind: package` row: `kind, name, summary, version, license,
author, maintainer, requires_python, keywords, classifiers, links,
downloads_30d, wheels, pypi_url`.

## Rules

- Download counts come from pypistats.org; failures degrade to empty
  fields, not errors
- Call meta-query(terms="fetch-tool-conventions") to find the skill for the shared caching and error-handling contract that PyPI fetches follow.