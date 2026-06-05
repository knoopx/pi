---
name: duckduckgo-search
type: tool
command: ./duckduckgo-search.nu
description: >-
  Default web search tool using DuckDuckGo, returns title, URL, and snippet. URLs
  are clean direct target links (DuckDuckGo redirect wrappers are unwrapped). Use
  to search the web for general information.
category: Research
subcategory: web-search
parameters:
  query:
    type: string
    description: Search query string
keywords: duckduckgo, search, web, ddg
related:
  - web-fetch
  - arxiv-fetch

---
Search the web via DuckDuckGo. Returns result titles, URLs, and snippets.

## Usage

`duckduckgo-search(query="nushell shell")`
`duckduckgo-search(query="duckdb analytics")`

## Output

Markdown table columns: `rank`, `title`, `url`, `snippet`

## Rules

- URLs are clean, direct target links — DuckDuckGo redirect wrappers (`duckduckgo.com/l/?uddg=...`) are unwrapped to the encoded `uddg` target
- Snippets are truncated to 100 characters
- Output is a markdown table
- Search errors come back as result text, not tool failures