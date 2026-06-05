---
name: vcs-hunk-list
type: tool
command: ./vcs-hunk-list.nu
description: Lists the diff hunks of a revision in a jujutsu repo (wraps the jj-hunk CLI); the repo root is inferred by walking up from the working directory (10 levels) to the first directory with a `.jj/` marker (jj-only). A location without a `.jj/` marker yields status `unsupported` with a `jj git init` error. Accepts jj change IDs, jj commit IDs, or revsets (e.g. @, @-). Returns a markdown status row with the resolved identities (`rev  git  change  status`, where `git` is the short commit hash read via jj's `commit_id` template keyword — a jj data column, not git tooling) + a compact markdown hunk table (`file  hunk  type  before  after`, one row per hunk) — callers use vcs-file-diff for full diff content; `details` carries `rev`, `git`, `change`, `status`, `hunk_count`, `error`. Use when identifying which hunks to select for a split.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, hunk, list, revision, change-id
related:
  - vcs-file-diff
  - vcs-hunk-split
parameters:
  rev:
    type: string
    required: true
    description: Revision to list hunks for — a jj change ID, jj commit ID, or revset (e.g. @, @-).
  files:
    type: string
    required: false
    description: Comma-separated glob patterns limiting which files' hunks are listed (e.g. "src/**/*.c").
---
# VCS Hunk List

Lists the diff hunks of a single revision in a jujutsu repository. The tool abstracts the hunk CLI away: the caller supplies only a revision (and optional file globs) and receives a compact, bounded result — a markdown status row with the RESOLVED identities of the revision plus one row per hunk (file, hunk id, type, before/after line positions). No raw diff-line content is ever returned; use `vcs-file-diff` for full diff content. The repo root is inferred by walking up (10 levels) from the working directory to the first directory with a `.jj/` marker. The tool is jj-only: a location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``. No other VCS is ever read or executed; git is forbidden and no git command is run. The revision may be a jj change ID, a jj commit ID, or a revset (e.g. `@`, `@-`).

**Parameters:**
- `rev` (required) — revision to list hunks for: a jj change ID, a jj commit ID, or a revset (e.g. `@`, `@-`).
- `files` — comma-separated glob patterns limiting which files' hunks are listed (e.g. `"src/**/*.c,tests/*"`).

**Examples:**
```
vcs-hunk-list(rev="@-")
vcs-hunk-list(rev="xtwxympwummn", files="workspace/all/minui/*.c")
vcs-hunk-list(rev="b59310ec")   # jj commit hash
```

**Output:** a markdown status block — header `rev  git  change  status` plus one data row carrying the RESOLVED identities of the revision (the short commit hash read via jj's `commit_id` template keyword — a jj data column, not git tooling — and the short jj change ID, not the raw `rev` you supplied) — then a compact hunk table with header `file  hunk  type  before  after` and ONE ROW PER HUNK (one line per hunk, never per diff line). The `hunk` column is the full content-addressed hunk id (`hunk-` + 64 hex) — accepted as-is by the vcs-hunk-split spec; `before` / `after` are `start-linecount` positions (e.g. `1-3`). `details` keys: `rev`, `git`, `change`, `status` (`"ok"` | `"empty"` | `"failed"` | `"unsupported"`), `hunk_count`, `error` (empty on success).

**Rules:**
- Read-only: the repository is never mutated. Per the read-only VCS policy in `version-control-with-jujutsu`, the agent reads VCS state only through the vcs-tools.
- Domain failures (missing `rev`, no jj repo, unresolvable revision, CLI failure) emit a plain error line in the result text with no table header, and the status in `details`; the tool always returns a well-formed result.
- A revision whose diff matches no hunks (or matches no `files` glob) yields status `empty` and the text says `no hunks for <rev>`.
- An unresolvable revision (unknown change ID / commit ID / revset) degrades to empty `git` / `change` identity fields and status `failed`.
- A location without a `.jj/` marker yields status `unsupported` with the `jj git init` error.

**Use when** you need to inspect or count the individual diff hunks of a jujutsu revision, or map hunks to semantic groups before a hunk-level selection (see `jujutsu-hunk-selection`; the list → select → split workflow ends in `vcs-hunk-split`). For the full diff content of a file between two revisions, use `vcs-file-diff`.