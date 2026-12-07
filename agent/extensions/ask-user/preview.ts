import {
  Markdown,
  type MarkdownTheme,
  truncateToWidth,
  wrapTextWithAnsi,
} from "@earendil-works/pi-tui";
import type { QuestionOption } from "./types";

interface PreviewContext {
  selectedIndex: number;
  commentEnabled: boolean;
  searchQuery: string;
  mdTheme: MarkdownTheme | undefined;
  isCommentToggleRow: (
    index: number,
    filteredOptions: QuestionOption[],
  ) => boolean;
  isFreeformRow: (
    index: number,
    filteredOptions: QuestionOption[],
  ) => boolean;
  dimText: (value: string) => string;
}

export function buildPreviewLines(
  width: number,
  filteredOptions: QuestionOption[],
  maxLines: number,
  ctx: PreviewContext,
): string[] {
  if (maxLines <= 0) return [];

  const { selectedIndex, commentEnabled, searchQuery, mdTheme } = ctx;

  let md = "";

  if (ctx.isCommentToggleRow(selectedIndex, filteredOptions)) {
    md += "## Additional context\n\n";
    md += `Currently: **${commentEnabled ? "Enabled" : "Disabled"}**\n\n`;
    md +=
      "Turn this on when the selected option needs extra explanation before the tool submits.\n";
  } else if (ctx.isFreeformRow(selectedIndex, filteredOptions)) {
    md += "## Custom response\n\n";
    md += "Open the editor to write **any** answer.\n\n";
    md += "*Use this when none of the listed options fit.*\n";
    if (searchQuery) {
      md += `\n> Current filter: \`${searchQuery}\`\n`;
    }
  } else {
    const selected = filteredOptions[selectedIndex];
    if (!selected) {
      md += "*No option selected*\n";
    } else {
      md += `## ${selected.title}\n\n`;
      md += `${selected.description}\n`;
      md += `\n---\n\nPress \`Enter\` to select this option.\n`;
      if (searchQuery) {
        md += `\n> Filter: \`${searchQuery}\`\n`;
      }
    }
  }

  let lines: string[];
  if (mdTheme) {
    const mdComponent = new Markdown(md.trim(), 0, 0, mdTheme);
    lines = [...mdComponent.render(width)];
  } else {
    lines = [];
    for (const line of wrapTextWithAnsi(md.trim(), Math.max(10, width))) {
      lines.push(truncateToWidth(line, width, ""));
    }
  }

  while (lines.length > 0 && lines[lines.length - 1]?.trim() === "") {
    lines.pop();
  }

  if (lines.length <= maxLines) return lines;
  if (maxLines === 1)
    return [truncateToWidth(ctx.dimText("…"), width, "")];

  const visibleLines = lines.slice(0, maxLines - 1);
  visibleLines.push(truncateToWidth(ctx.dimText("…"), width, ""));
  return visibleLines;
}
