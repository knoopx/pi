---
name: terminate-session-agent-end
type: hook
event: agent_end
command: ./terminate-session-agent-end.nu
description: "On a clean agent_end turn, terminates the subagent's pi session in-process via the terminateSession directive; when the session's subtasks file lists any pending or in_progress subtask, emits a sendMessage CustomMessage record ({customType: subtask-reminder, content: [text entry], display: true}) listing each open subtask instead of terminating; silent for non-subagent sessions and interrupted turns."
keywords: [terminateSession, sendMessage, subtask-reminder, agent_end, hook, subagent, agent-spawn, pi]
category: Orchestration
subcategory: Agent
timeout: 30000
related:
  - turn-stats-agent-end
---
When a subagent session's turn ends cleanly, the hook emits the scripting-bridge `terminateSession` directive, which the bridge applies in-process (a graceful pi shutdown) and strips so it never reaches the model. The hook fires on the agent_end event and is scoped to subagent sessions only: it checks the TERMINATE_SESSION environment variable that agent-spawn exports for child processes, so it never fires in the orchestrator's own session. The terminateSession directive is suppressed when the turn was interrupted or ended in an error rather than a normal stop, and when the session's subtasks file (`<state-root>/pi/<sid>/subtasks.json`) lists any pending or in_progress subtask - a session with work outstanding is never terminated; instead the hook pushes a `sendMessage` reminder record (customType `subtask-reminder`, one text content entry listing each open subtask, display true) so the subagent sees the outstanding work; the check fails open (an absent or unparseable subtasks file means no pending subtasks, so termination proceeds). The `<sid>` in that path is resolved from the payload's `context.sessionManager.sessionId` via structured parsing — the hook parses the JSON payload with a proper parser and never extracts structured fields by string/regex manipulation of the raw text. It protects against subagents finishing their work but never shutting down their pi process, which would leave a zombie session lingering in the tab list.
