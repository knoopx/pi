---
name: vcs-log
type: tool
command: ./vcs-log.nu
description: Lists the commit log of a jujutsu repo; auto-detects the repo by walking up from the working directory (10 levels) to the first directory with a `.jj/` marker. Builds a jj revset from the optional revision scope and bookmark, and returns a bounded markdown commit table. `details` carries `vcs`, `rev`, `status`, `commit_count`, `error`. Jujutsu-only — a location without a `.jj/` marker yields status `unsupported` with an error pointing to `jj git init`. Read-only. Use when browsing recent history or finding a revision by bookmark.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, log, commit, history, revision, revset, bookmarks
related:
  - vcs-oplog
  - vcs-file-history
  - vcs-file-history-show
parameters:
  rev:
    type: string
    required: false
    description: Revision scope — a jj change ID, jj commit ID, or revset (e.g. @, @-); the repo root is inferred by walking up from the working directory. Empty means the full log.
  bookmark:
    type: string
    required: false
    description: Bookmark name — resolves the `bookmarks(<name>)` revset, intersected with `rev` when both are given.
  oldest_first:
    type: boolean
    required: false
    description: Oldest-first ordering (jj `--reversed`).
  limit:
    type: number
    required: false
    default: 25
    description: Maximum number of commits to return.
  offset:
    type: number
    required: false
    default: 0
    description: Skip the first N commits before applying limit (default 0).
  format:
    type: string
    required: false
    default: compact
    description: 'compact (change, commit, author, date, description) or full (adds bookmarks, tags, files).'
---
# VCS Log

Lists the commit log of a jujutsu repository. The tool abstracts the log CLI away: the caller supplies only a revision scope, an optional bookmark filter, a limit, and a format, and receives a bounded markdown commit table — never the CLI's flag surface. The repo root is inferred by walking up (10 levels) from the working directory to the first directory with a `.jj/` marker.

The tool is jj-only: a location without a `.jj/` marker is not a jj repo: it yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``, and no other VCS is read or executed.

**Parameters:**
- `rev` — revision scope: a jj change ID, jj commit ID, or a revset (e.g. `@`, `@-`). Empty means the full log.
- `bookmark` — a bookmark name. Resolved as the `bookmarks(<name>)` revset, intersected with `rev` when both are given.
- `oldest_first` — boolean. Oldest-first ordering (jj `--reversed`).
- `limit` — maximum number of commits to return (default 25).
- `offset` — skip the first N commits before applying limit (default 0); jj has no native offset, so `limit + offset` rows are fetched and the first `offset` are dropped.
- `format` — `"compact"` (change, commit, author, date, description) or `"full"` (adds bookmarks, tags, files; the files column is never truncated).

**Examples:**
```
vcs-log(rev="@-", limit=5)
vcs-log(bookmark="main", limit=10)
vcs-log(oldest_first=true, format="full")
```

**Output:** a markdown status row with header `vcs  rev  status` (the `rev` column is the effective revset, or `(all)` when none) — then either a markdown commit table with header `change  commit  author  date  description` (compact) or `change  commit  author  date  description  bookmarks  tags  files` (full), or an empty message when nothing matches. `details` keys: `vcs` (`"jj"` or `""` when unsupported), `rev` (the caller's `rev`), `status` (`"ok"` | `"empty"` | `"failed"` | `"unsupported"`), `commit_count`, `error` (empty on success).

**Rules:**
- Read-only: only `jj log` is run; the repository is never mutated. Per the read-only VCS policy in `version-control-with-jujutsu`, the agent reads VCS state only through the vcs-tools.
- Domain failures (no `.jj/` marker found — the jj-init error above, an unresolvable revset) emit a plain error line in the result text with no table, and the status in `details`; the tool always returns a well-formed result.
- A filter that matches no commits yields status `empty` and the text says `no commits match <revset>`.

**Use when** you need to browse or count the commits under a revision scope or a bookmark, or inspect recent history in a jujutsu repo. If a repo has no `.jj/` marker yet, run `jj git init` in it first (jj is git-compatible), then the tool works. For the single-commit op-log (jj operations, not commits), use `vcs-oplog`. For per-file history, use `vcs-file-history`.
