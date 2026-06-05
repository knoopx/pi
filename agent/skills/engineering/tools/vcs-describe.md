---
name: vcs-describe
type: tool
command: ./vcs-describe.nu
description: Sets the description message of a revision in a jujutsu repo by jj change ID, jj commit ID, or revset; walks up from the process working directory (10 levels) to the first directory with a `.jj/` marker; verifies the post-state. WRITE operation — mutates VCS state; only run when the user explicitly requests the change. Jujutsu-only — a location without a `.jj/` marker yields status `unsupported` with an error pointing to `jj git init`. Use when renaming or editing a commit message.
category: Engineering
subcategory: VCS
keywords: vcs, jj, jujutsu, describe, amend, rewrite, change-id, write
related:
  - vcs-file-history
  - vcs-file-diff
parameters:
  hash:
    type: string
    required: true
    description: The revision — a jj change ID, jj commit ID, or revset.
  message:
    type: string
    required: true
    description: The new description message (may be multiline).
---
# VCS Describe

Sets the description message of a revision in a jujutsu repository, identified by jj change ID, jj commit ID, or revset. The repo root is inferred by walking up (10 levels) from the working directory to the first directory with a `.jj/` marker. A location without a `.jj/` marker is not a jj repo: the result is the jj-init error ``not a jj repo — run `jj git init` to initialize the jj repo (jj is git-compatible)`` (status `unsupported`), and no other VCS is read or executed.

After a successful mutation, the revision is re-resolved so the result surfaces the post-state identities.

**Parameters:**
- `hash` (required) — the revision: a jj change ID, jj commit ID, or revset.
- `message` (required) — the new description message (may be multiline).

**Examples:**
```
vcs-describe(hash="xtwxympwummn", message="docs(test): rewritten message")
vcs-describe(hash="5ac045bc7b46", message="feat(x): via commit ID")
```

**Output:** a markdown table — header `commit  change  message  status` plus one data row carrying the RESOLVED post-state: the short commit ID, the jj change ID, the first line of the new message, and the status. `details` mirrors the row and additionally carries the PREVIOUS identities (`previous_commit`, `previous_change`) captured before the mutation, so a working-copy rewrite (new change ID) stays visible. `details` keys: `commit`, `change`, `previous_commit`, `previous_change`, `status` (`"ok"` | `"failed"` | `"unsupported"`), `error`.

**Rules:**
- **WRITE operation — explicit user request only.** Per the read-only VCS policy in `version-control-with-jujutsu`, the agent runs no VCS write command on its own initiative; this tool is the one registered VCS write and is invoked ONLY when the user explicitly asks to change a commit/revision description. Never run it speculatively or as part of a workflow.
- **Manual rollback, not this tool.** A wrong change is rolled back by editing the affected files back to the correct content with edit and write tools — never by rewriting commits. `vcs-describe` updates a description the user asked to change; it is not a rollback mechanism.
- When a working-copy rewrite produces a new change ID, the original revision may no longer resolve; the result reports both the old and the new identities in `details`.
- An unresolvable revision (unknown change ID / commit ID) yields status `failed` with the previous identity keys empty.
- A location without a `.jj/` marker yields status `unsupported` and the jj-init error line.

**Use when** the user explicitly asks to rewrite a commit/revision description message in a jujutsu repo. For read-only inspection of revisions, use `vcs-file-history(path=...)` or `vcs-file-diff(path=..., from=..., to=...)` instead.
