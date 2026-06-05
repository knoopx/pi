---
name: vcs-file-history
type: tool
command: ./vcs-file-history.nu
description: Shows commit history for a file in a jujutsu repo; the repo root is inferred by walking up to the first directory with a `.jj/` marker (jj-only). A location without a `.jj/` marker yields status `unsupported` with a `jj git init` error. Returns a markdown table where every row surfaces BOTH the resolved commit hash (`hash`, read via jj's `commit_id` template keyword — a jj data column, not git tooling) and the jj change ID (`change`). Accepts jj change IDs, jj commit IDs, or revsets. Use when tracing a file's modification history.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, log, history, commit, change-id, files
related:
  - vcs-file-history-show
  - vcs-log
parameters:
  path:
    type: string
    required: true
    description: File path (absolute or relative to the working directory), or a revision ID (jj change ID, jj commit ID, or revset); the repo root is inferred by walking up from it.
  limit:
    type: number
    required: false
    default: 20
    description: Maximum number of revisions to return.
  offset:
    type: number
    required: false
    default: 0
    description: Skip the first N revisions before applying limit (default 0).
---
# VCS File History

Shows the commit history of a file (or revision) in a jujutsu repository. The repo root is inferred by resolving `path` (absolute, or relative to the working directory) and walking up (10 levels) from its parent directory to the first directory with a `.jj/` marker; if that walk finds nothing, it falls back to the working directory. The tool is jj-only: a location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``. No other VCS is ever read or executed; git is forbidden and no git command is run.

**Parameters:**
- `path` (required) — file path (absolute, or relative to the working directory), or a revision ID: a jj change ID, jj commit ID, or revset.
- `limit` — maximum number of revisions to return (default 20).
- `offset` — skip the first N revisions before applying limit (default 0); jj has no native offset, so `limit + offset` rows are fetched and the first `offset` are dropped.

**Examples:**
```
vcs-file-history(path="agent/SYSTEM.md", limit=3)
vcs-file-history(path="/home/knoopx/Projects/knoopx/cmdkit/src/main.rs")
vcs-file-history(path="xtwxympwummn")   # jj change ID
```

**Output:** a markdown table, numbered rows 1..N. Columns: `#  hash  change  author  date  subject`. `hash` is always the resolved commit hash (read via jj's `commit_id` template keyword — a jj data column, not git tooling); `change` is the jj change ID.

**Rules:**
- Read-only: the repository is never mutated. Per the read-only VCS policy in `version-control-with-jujutsu`, the agent reads VCS state only through the vcs-tools and never runs direct jj commands; the agent writes VCS state only when the user explicitly requests it.
- A wrong change is rolled back MANUALLY by editing the affected files back to the correct content — never by reverting, undoing, restoring, or rewriting commits.
- `path` accepts a file path or a revision ID (jj change ID, jj commit ID, or revset); all three forms are resolved.
- When no revision touches the path, the result text is `no commits touch <path>` (status `empty`). When no jj repo is found, the result is the `jj git init` unsupported error (status `unsupported`).

**Use when** you need the combined commit history of a file, read through the vcs-tools per the read-only VCS policy in `version-control-with-jujutsu` rather than running jj commands yourself. Follow-ups: for the file content at a specific revision use `vcs-file-history-show(path=..., hash=...)`; to compare two revisions use `vcs-file-diff(path=..., rev=..., to=...)`.

