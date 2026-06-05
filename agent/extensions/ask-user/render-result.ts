import type {
  AgentToolResult,
  Theme,
  ToolRenderResultOptions,
} from "@earendil-works/pi-coding-agent";
import { Text } from "@earendil-works/pi-tui";
import type { AskUserDetails } from "./types";

export function renderResult(
  result: AgentToolResult<AskUserDetails>,
  options: ToolRenderResultOptions,
  theme: Theme,
): Text {
  // pi 0.84.1's ToolRenderResultOptions omits `isError` in the d.ts, but
  // the TUI passes it (tool-execution.js: isError: this.result?.isError ?? false).
  const renderOptions = options as typeof options & { isError?: boolean };
  const details = result.details as
    | (AskUserDetails & { error?: string })
    | undefined;

  if (details?.error) {
    return new Text(theme.fg("error", `✗ ${details.error}`), 0, 0);
  }

  if (renderOptions.isError) {
    const message =
      result.content
        ?.map((part) => (part.type === "text" ? part.text : ""))
        .join("\n")
        .trim() || "Error";
    return new Text(theme.fg("error", `✗ ${message}`), 0, 0);
  }

  if (options.isPartial) {
    const waitingText =
      result.content
        ?.map((part) => (part.type === "text" ? part.text : ""))
        .join("\n")
        .trim() || "Waiting for user input...";
    return new Text(theme.fg("muted", waitingText), 0, 0);
  }

  if (!details) {
    return new Text(theme.fg("warning", "Cancelled"), 0, 0);
  }

  const answers = details.answers ?? [];
  if (details.cancelled || answers.length === 0) {
    const note =
      answers.length > 0
        ? ` (answered ${answers.length} before cancellation)`
        : "";
    return new Text(theme.fg("warning", `Cancelled${note}`), 0, 0);
  }

  let body = "";
  answers.forEach((answer, index) => {
    const chosen =
      answer.selected.length > 0 ? answer.selected.join(", ") : "(custom)";
    const prefix =
      answers.length > 1
        ? `${index + 1}. [${answer.id}] `
        : `[${answer.id}] `;
    body += `${prefix}${chosen}`;
    if (answer.custom !== undefined) {
      body += ` — ${answer.custom}`;
    }
    if (index < answers.length - 1) body += "\n";
  });

  let text = theme.fg("success", "✓ ") + theme.fg("accent", body);
  if (options.expanded) {
    text += `\n${theme.fg("dim", JSON.stringify({ answers }))}`;
  }

  return new Text(text, 0, 0);
}
