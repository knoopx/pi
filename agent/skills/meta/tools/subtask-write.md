---
name: subtask-write
type: tool
command: ./subtask-write.nu
description: "Record and update a structured task list for the current work. Send the ENTIRE list every call — it REPLACES the previous list (there are no partial updates, no per-item edits). Use it to plan multi-step DELEGATED work and show progress: add one subtask per concrete step before you start. The list is never a licence to delegate: a task that names one artifact and needs no specialized domain knowledge is executed inline with no list (protocol-rules trivial-tasks-run-inline, classify-task-size-before-planning). Mark every subtask being actively worked on `in_progress` — several at once when work genuinely runs in parallel (e.g. concurrent subagents or background commands), one for sequential work; while work remains, at least one task should be `in_progress`. Mark a subtask `completed` the moment it is done (do not batch completions), and allow no `in_progress` item only once all work is complete. Never add the final report/response as a subtask item — it is the session's output (the last assistant message), not a work step (see protocol-rule `final-response-is-not-a-tracked-task`). Skip the list for trivial single-step tasks. Statuses: `pending` (not started), `in_progress` (being worked on now), `completed` (finished). Items whose content names a VCS check (any jj, git, or jujutsu command word) are rejected with an error naming the offending items — VCS operations are the user's domain (protocol-rule vcs-is-user-concern)."
category: Meta
subcategory: Task-Management
parameters:
  subtasks:
    type: array
    required: true
    items:
      type: object
      required:
      - content
      - status
      - agent
      properties:
        content:
          type: string
          required: true
        status:
          type: string
          required: true
        agent:
          type: string
          required: true
          description: >-
            Required non-empty string naming the owner of this subtask. `self`
            (aliases `inline`, `this-session`) means this session executes the step
            in place — the owner used for the single-artifact steps classified
            inline by trivial-tasks-run-inline.
    description: >-
      Array of subtask items; each item carries content (non-empty string), status
      (one of pending, in_progress, completed), and agent (required non-empty string
      naming the step owner — `self`, or its aliases, for a step this session runs
      inline). Extra keys beyond content/status/agent are ignored. The whole list
      replaces the previous one.
keywords:
- subtask
- planning
- progress
- status
- subtask-write
- kitty-tab-title
related:
  - session-subtasks
---
Records and updates a structured task list for the current work. Each call replaces the entire list — there are no partial updates or per-item edits, so send the whole list every time. Takes `subtasks` (required, an array of items where each carries `content` (non-empty string), a `status` of `pending`, `in_progress`, or `completed`, and `agent` (required non-empty string naming the owner of this subtask: `self` — aliases `inline`, `this-session` — marks a step this session executes in place); extra keys beyond `content`/`status`/`agent` are ignored). Returns a confirmation with the status counts and the full list rendered with status icons. Each call writes the whole list as the per-session snapshot `~/.local/state/pi/<session-id>/subtasks.json` — the per-session root is the single location; a missing session id returns an explicit error naming the missing input. Use to plan multi-step work: add one subtask per concrete step before starting, mark items `in_progress` while they are being worked on (several at once when work genuinely runs in parallel, one for sequential work), and mark each `completed` the moment it finishes. Skip the list for trivial single-step tasks. Items whose `content` names the final report/response (case-insensitive) are silently dropped from the list — the final report is the session's output (the last assistant message), never a tracked work step (protocol-rule `final-response-is-not-a-tracked-task`). Items whose `content` names a VCS check or command (any standalone jj, git, or jujutsu word — e.g. `jj status`, `jj check`, `git diff`) are rejected with an error naming the offending items: VCS operations are the user's domain (protocol-rule `vcs-is-user-concern`), so remove VCS steps from the list; report own edits from the agent's own edit history, never from VCS output.

`subtask-write(subtasks=[{"content":"step 1","status":"in_progress","agent":"self"},{"content":"step 2","status":"pending","agent":"self"}])`
`subtask-write(subtasks=[{"content":"step 1","status":"completed","agent":"self"},{"content":"step 2","status":"in_progress","agent":"inline"}])`
