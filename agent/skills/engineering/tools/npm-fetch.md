---
name: npm-fetch
type: tool
command: ./npm-fetch.nu
description: >-
  Fetches full npm package details (readme, versions, dependencies, maintainers)
  from the npm registry. Use when inspecting package metadata, dependency trees, or
  API docs before installation.
category: Research
subcategory: npm
parameters:
  source:
    type: string
    required: true
    description: npm package URL (https://www.npmjs.com/package/<name>) or bare package name
keywords: npm, package, registry, readme, dependencies, versions, fetch
related: npm-search-packages, pypi-fetch, web-curator

---
Fetch full npm package details (readme, versions, dependencies, maintainers)
from the npm registry.

## Accepted Input

npm package URLs (`https://www.npmjs.com/package/<name>`) or bare package
names, including scoped packages (`@scope/name`).

## Usage

`npm-fetch(source="https://www.npmjs.com/package/express")`
`npm-fetch(source="express")`
`npm-fetch(source="@scope/package-name")`

## Output

Markdown table. Single `kind: package` row: `kind, name, description, version,
license, author, maintainers, keywords, dependencies, homepage,
repository, published, npm_url`.

## Rules

- Dist-tags and readme are summarized, not dumped in full
- Call meta-query(terms="fetch-tool-conventions") to find the skill for the shared caching and error-handling contract that npm registry fetches follow.