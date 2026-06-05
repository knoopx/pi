---
name: kitty-tab-title-before-agent-start
type: hook
event: before_agent_start
timeout: 10000
command: ./kitty-tab-title-before-agent-start.nu

description: At session start, the tab title is set to the first 20 grapheme clusters of the user's prompt; subagent sessions are skipped to preserve the agent-spawn and subtask-write tab titles.
category: Engineering
subcategory: Kitty
keywords: kitty, terminal, title, tab, window, before_agent_start, hook
related: kitty-remote-control, kitty-terminal-control, prettier
---
This hook sets the kitty terminal window title to a short excerpt of the user's prompt so the active session is identifiable at a glance in the tab bar. At session start the title is the first 20 grapheme clusters of the prompt, with newlines replaced by spaces. Subagent sessions launched by agent-spawn are deliberately skipped so the tab keeps showing the delegation label or subtask-write title that the spawner set, which is more informative than the raw delegation task text. The hook does nothing when the session is not running inside a kitty terminal or when the prompt is empty. The only observable effect is the tab title changing in the kitty window; there is no message injected into the conversation. It protects against the common situation where several agent sessions run in different tabs and the user cannot tell which one is active or what task each is working on.