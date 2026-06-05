---
name: github-fetch
type: tool
command: ./github-fetch.nu
description: >-
  Fetches GitHub content via the `gh` CLI — repos, files, trees, PRs, issues,
  releases, commits, and search. Use when researching open-source projects, checking
  PR status, or reading remote code.
category: Research
subcategory: github
parameters:
  source:
    type: string
    required: true
    description: A https://github.com/ URL (repo, file, PR, issue, release, commit, user, search) or a raw file URL (raw.githubusercontent.com/owner/repo/ref/path)
keywords: >-
  github, gh, cli, repositories, pull requests, issues, releases, commits,
  search, fetch
related: web-fetch, web-curator

---
Fetches GitHub content from `https://github.com/` URLs and returns the
result as a markdown table (one header row + data rows); file content is
displayed inline as raw content after a metadata table.

## Supported URL Types

| URL pattern | Returns |
|---|---|
| `github.com/owner/repo` | Repo metadata |
| `github.com/owner/repo/blob/branch/path` | File content (base64 decoded) |
| `raw.githubusercontent.com/owner/repo/ref/path` | Raw file content |
| `github.com/owner/repo/tree/branch/path` | Directory listing |
| `github.com/owner/repo/pull/N` | Pull request details |
| `github.com/owner/repo/issues/N` | Issue with comments |
| `github.com/owner/repo/releases/tag/TAG` | Release details |
| `github.com/owner/repo/commit/SHA` | Commit details + files |
| `github.com/search?q=QUERY&type=TYPE` | Repos, code, issues, commits, users |
| `github.com/username` | User profile |

## Usage

`github-fetch(source="https://github.com/owner/repo")`
`github-fetch(source="https://github.com/nushell/nushell")`
`github-fetch(source="https://github.com/owner/repo/pull/123")`

## Output

Ranked list rows lead with `rank` (1-based position in the returned
list):

- Directory listing (`/tree/...`): `rank, name, type, size, path`
- Releases list: `rank, name, tag, published_at`
- Search results: `rank, repo, path` (code); `rank, title, state, owner, repo, number` (issues); `rank, sha, repo, author` (commits); `rank, login, public_repos, followers` (users); `rank, name, description, stars, language, owner` (repos)

Single-resource rows (repo, file, PR, issue, release, commit, user
profile) have no `rank` column.

File rows (`/blob/...`) are the exception: the file content is displayed
inline as raw content after a single-row metadata table (`name, size,
type, path`), separated by a blank line — not inside a transposed table
cell, so newlines are preserved.

## Rules

- Rejects URLs that are neither `github.com` nor `raw.githubusercontent.com`
- Requires the `gh` CLI to be installed and authenticated
- Results are cached for 24h under `~/.cache/pi/webfetch/`
- Errors come back as result text, not tool failures