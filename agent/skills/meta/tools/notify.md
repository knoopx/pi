---
name: notify
type: tool
command: ./notify.nu

description: Inform the user what is happening. Notify on phase changes, mutations, and task completion. Keep messages high-level. Use when a multi-step task is in progress and the user needs a progress update.
category: Engineering
subcategory: Notifications
keywords: notify, notification, tts, desktop, notify-send, playerctl, inform
related: kitty-tab-title-before-agent-start
parameters:
  message:
    type: string
    required: true
    description: The notification message
---
**Inform the user what is happening.**

Delivers a short, high-level message to the user — either spoken aloud (TTS) or as a desktop notification. Use at phase changes, before/after mutations, and at task completion. Keep messages brief.

**Parameters:**
- `message` (required) — the notification message

**Examples:**
`notify(message="Task completed")` announces a phase change. `notify(message="Migrating 120 files to new layout")` informs the user before a mutation.

**Behavior:**
- With TTS enabled, the message is spoken aloud; currently-playing audio is paused while the message speaks and resumes afterwards.
- Without TTS, a desktop notification is shown instead.
- The TTS toggle lives in `~/.pi/agent/settings.json` (`notification.tts`) and is set outside this tool.

**Output:** a confirmation text — `Notification sent via TTS` (TTS path) or `Notification sent successfully` / `Failed to send notification: <err>` (desktop path). Machine-readable status: `status: ok` or `status: failed`.