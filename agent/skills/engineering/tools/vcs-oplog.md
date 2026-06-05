---
name: vcs-oplog
type: tool
command: ./vcs-oplog.nu
description: Lists the jujutsu operation log (one row per jj operation); auto-detects the repo by walking up from the working directory (10 levels) to the first directory with a `.jj/` marker. The op log is a jujutsu concept, so a location without a `.jj/` marker yields status `unsupported` with an error pointing to `jj git init`. Returns a bounded markdown op-log table (`op  time  description`) plus a markdown status row; `details` carries `vcs`, `status`, `op_count`, `error`. Use when debugging jj state or undoing operations.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, op log, operation, history, revision
related:
  - vcs-log
  - vcs-file-history
parameters:
  limit:
    type: number
    required: false
    default: 25
    description: Maximum number of operations to return.
  offset:
    type: number
    required: false
    default: 0
    description: Skip the first N operations before applying limit (default 0).
  oldest_first:
    type: boolean
    required: false
    description: Oldest-first ordering (jj `--reversed`).
  format:
    type: string
    required: false
    default: compact
    description: 'compact (op truncated to 12 chars, description truncated to 120 chars) or full (full op id and untruncated description).'
---
# VCS Op Log

Lists the jujutsu operation log (op log) — one row per jj operation. The tool abstracts `jj op log` away: the caller supplies only a limit, an ordering, and a format, and receives a bounded markdown op-log table — never the CLI's flag surface. The repo root is inferred by walking up (10 levels) from the working directory to the first directory with a `.jj/` marker.

The op log is a jujutsu concept with no equivalent in other VCSs. A location without a `.jj/` marker is not a jj repo: it yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``, and no other VCS is read or executed.

**Parameters:**
- `limit` — maximum number of operations to return (default 25).
- `offset` — skip the first N operations before applying limit (default 0); jj has no native offset, so `limit + offset` rows are fetched and the first `offset` are dropped.
- `oldest_first` — boolean. Oldest-first ordering (jj `--reversed`).
- `format` — `"compact"` (op id truncated to 12 chars, description truncated to 120 chars) or `"full"` (full op id and untruncated description).

**Examples:**
```
vcs-oplog(limit=10)
vcs-oplog(limit=20, oldest_first=true)
vcs-oplog(limit=5, format="full")
```

**Output:** a markdown status row with header `vcs  status` — then either a markdown op table with header `op  time  description` (one row per operation; `op` is the operation id, `time` is the op start/end timestamps) or an empty message when the log is empty. `details` keys: `vcs` (`"jj"`, or `""` when unsupported), `status` (`"ok"` | `"empty"` | `"failed"` | `"unsupported"`), `op_count`, `error` (empty on success).

**Rules:**
- Read-only: only `jj op log` is run; the repository is never mutated. Per the read-only VCS policy in `version-control-with-jujutsu`, the agent reads VCS state only through the vcs-tools.
- Domain failures (no `.jj/` marker found — the jj-init error above) emit a plain error line in the result text with no table, and the status in `details`; the tool always returns a well-formed result.
- A location without a `.jj/` marker yields status `unsupported` and the jj-init error line.

**Use when** you need to see the sequence of jj operations (snapshots, updates, undos) that led to the current repo state, or bound how far back the op history reaches. For the commit log (commits, not jj operations), use `vcs-log`.
