---
name: vcs-conflicts
type: tool
command: ./vcs-conflicts.nu
description: "Returns the ACTUAL unresolved conflicts of a jujutsu repository: the conflicted revisions (via the plural `conflicts()` revset) and, per revision, the conflicted files with their sides (e.g. `2-sided conflict`). One row per conflicted file: rev, change, commit, path, sides, status. Jujutsu-only — a location without a `.jj/` marker yields status `unsupported` with an error pointing to `jj git init`. Read-only. Defaults to the working copy (`@`); pass `rev` to widen the scope. Use when identifying conflicts that need resolution."
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, conflicts, conflict, merge, unresolved, revision, file
related:
  - vcs-log
  - vcs-file-diff
parameters:
  rev:
    type: string
    required: false
    description: 'Revision scope — a jj change ID / commit ID / revset (e.g. @, @-); the search is `rev::conflicts()`. Empty = working copy only (default `@`).'
  path:
    type: string
    required: false
    description: Directory from which to walk up (10 levels) to the repo root (the first directory with a `.jj/` marker). Empty = process working directory.
---
# VCS Conflicts

Returns the actual unresolved conflicts of a jujutsu repository — not the log-table view of `vcs-log`, but the conflict data itself: which revisions contain conflicts, which files are conflicted in each, and the conflict sides (e.g. `2-sided conflict`, `3-sided conflict`).

Jujutsu-only: the repo root is inferred by walking up (10 levels) from `path` (or the working directory) to the first directory with a `.jj/` marker. A location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)`` — no other VCS is read or executed.

**Parameters:**
- `rev` — revision scope: a jj change ID / commit ID / revset (e.g. `@`, `@-`); the search becomes `rev::conflicts()`. Empty = working copy only (default `@`).
- `path` — directory from which to walk up to the repo root. Empty = process working directory.

**Examples:**
```
vcs-conflicts()
vcs-conflicts(rev="@")
vcs-conflicts(rev="@-", path="~/Projects/knoopx/ninfer")
```

**Output:** a markdown status row (`vcs  rev  status`), then a markdown table — one row per conflicted file — with header `rev  change  commit  path  sides  status` (`status` is `working-copy` for the working-copy revision, `commit` otherwise; `sides` empty only if `jj resolve --list` reported none). When nothing is conflicted, the text says `no conflicts found`. `details` keys: `vcs` (`"jj"`, or `""` when unsupported), `rev`, `status` (`"ok"` | `"none"` | `"unsupported"` | `"failed"`), `conflict_count` (conflicted revisions), `file_count` (table rows), `error` (empty on success).

**Rules:**
- Read-only: only `jj log` and `jj resolve --list` (list-only, no merge tool) are run; the repository is never mutated.
- Domain failures (no `.jj/` marker found — the jj-init error above, a jj error) emit a plain error line in the text with the status in `details`; the tool always returns a well-formed result.

**Use when** you need to know what is actually conflicted in a jujutsu repo — which files carry unresolved merge conflicts and their sides — instead of the revision-table view of `vcs-log`. For resolving, the user runs `jj resolve` (VCS is the user's domain).
