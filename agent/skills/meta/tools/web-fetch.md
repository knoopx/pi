---
name: web-fetch
type: tool
command: ./web-fetch.nu
description: >-
  Generic web fetcher — retrieves any URL and returns its content as clean text
  (HTML converted via obscura). Use when fetching web pages without a dedicated
  fetch tool.
category: Research
subcategory: web-fetch
parameters:
  source:
    type: string
    required: true
    description: Any http(s) URL
keywords: web, url, fetch, html, text, generic, markdown
related: >-
  arxiv-fetch, npm-fetch, pypi-fetch, reddit-fetch, stackoverflow-fetch,
  hackernews-fetch, youtube-fetch, pdf-fetch, github-fetch, web-curator

---
Fetch arbitrary web content as clean text: HTML pages are rendered and
converted to text, while markdown and plain text pass through unchanged.

## Usage

`web-fetch(source="https://example.com")`
`web-fetch(source="https://docs.nushell.sh")`

## Output

The page response directly — the raw page text (HTML converted to text via obscura; newlines preserved). No wrapper rows, no kind/source fields, no table headers.

The user requires direct page-response output from this tool, so no markdown table is emitted.

## Rules

- Use this only for sites without a dedicated fetch-* tool
- Call meta-query(terms="fetch-tool-conventions") to find the skill for the shared caching and error-handling contract that generic web fetches follow.