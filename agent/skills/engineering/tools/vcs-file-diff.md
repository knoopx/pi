---
name: vcs-file-diff
type: tool
command: ./vcs-file-diff.nu
description: Shows a git-format (unified) diff of a file between two revisions in a jujutsu repo; the repo root is inferred by walking up to the first directory with a `.jj/` marker (jj-only). A location without a `.jj/` marker yields status `unsupported` with a `jj git init` error. Accepts jj change IDs, jj commit IDs, or revsets. Use when comparing file changes across revisions.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, diff, unified-diff, revision, change-id
related:
  - vcs-file-history
parameters:
  path:
    type: string
    required: true
    description: File path (absolute or relative to the working directory), or `*` / empty to diff the whole tree; the repo root is inferred by walking up from it (from the working directory for `*` / empty).
  from:
    type: string
    required: true
    description: Revision to diff from — a jj change ID, jj commit ID, or revset.
  to:
    type: string
    required: false
    description: Second revision (jj change ID, jj commit ID, or revset); omit or pass "" to diff against the parent of `from`.
---
# VCS File Diff

Shows a git-format (unified) diff for a file between two revisions in a jujutsu repository. The repo root is inferred by resolving `path` (or the working directory when `path` is `*` / empty) and walking up (10 levels) to the first directory with a `.jj/` marker. The tool is jj-only: a location without a `.jj/` marker yields status `unsupported` with the error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)``. No other VCS is ever read or executed; git is forbidden and no git command is run. Revisions may be jj change IDs, jj commit IDs, or revsets.

**Parameters:**
- `path` (required) — file path (absolute, or relative to the working directory), or `*` / empty to diff the whole tree. The repo root is inferred by walking up from `path` (from the working directory for `*` / empty).
- `from` (required) — revision to diff from: a jj change ID, jj commit ID, or revset.
- `to` — second revision; omit or pass `""` to diff against the parent of `from`.

**Examples:**
`vcs-file-diff(path="agent/SYSTEM.md", from="pqlmnpxowrpx", to="xtwxympwummn")` diffs a file between two revisions. `vcs-file-diff(path="README.md", from="xtwxympwummn")` diffs a revision against its parent. `vcs-file-diff(path="*", from="pqlmnpxowrpx", to="xtwxympwummn")` diffs the whole tree.

**Output:** a markdown status table (columns `from_git  from_change  to_git  to_change  path  status`) with one data row carrying the RESOLVED identities of both ends (not the raw input you supplied): each `*_git` column is the resolved short commit hash (read via jj's `commit_id` template keyword — a jj data column, not git tooling), each `*_change` column the resolved short jj change ID — followed by a blank line and the raw unified-diff body. On a domain failure the text is the error message (no table). `details` keys: `from`, `to`, `path`, `status`, `diff_line_count`, `error`, plus the same resolved identity keys.

**Rules:**
- Read-only: the repository is never mutated. Per the read-only VCS policy in `version-control-with-jujutsu`, the agent reads VCS state only through the vcs-tools and never runs direct jj commands; the agent writes VCS state only when the user explicitly requests it.
- A wrong change is rolled back MANUALLY by editing the affected files back to the correct content — never by reverting, undoing, restoring, or rewriting commits.
- `to` omitted: jj diffs `from` against its parent, so `to_git` / `to_change` carry the parent's identities.
- Empty diff → status `empty` and the text says `no changes for <path> between <from> and <to>`; when `to` is omitted, `<to>` in that message reads `working copy`.
- An unresolvable revision degrades to empty identity fields instead of failing the whole result.
- A location without a `.jj/` marker yields status `unsupported` with the `jj git init` error.

**Use when** you need to see what changed in a file between two revisions, read through the vcs-tools per the read-only VCS policy in `version-control-with-jujutsu`.

