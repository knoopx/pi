import type { Theme } from "@earendil-works/pi-coding-agent";
import { DiffRow } from "./diff-row";
import { createEmptyDiffRow } from "./empty-rows";

type HighlightRange = { start: number; end: number };


type LineHighlighter = (
  text: string,
  theme: Theme,
  emphasized: boolean,
) => string;

function isInHighlightRange(
  lineNum: number,
  highlightRange: HighlightRange | undefined,
): boolean {
  return !!(
    highlightRange &&
    lineNum >= highlightRange.start &&
    lineNum <= highlightRange.end
  );
}

function renderSourceLine(
  text: string,
  lineNum: number,
  theme: Theme,
  highlightRange: HighlightRange | undefined,
  width: number,
  highlighter: LineHighlighter | undefined,
): string {
  const isHighlighted = isInHighlightRange(lineNum, highlightRange);
  const styledLine = highlighter
    ? highlighter(text, theme, isHighlighted)
    : isHighlighted
      ? theme.fg("accent", text)
      : text;
  const row = new DiffRow({
    line: ` ${styledLine}`,
    isDivider: false,
    theme,
  });
  return row.render(width)[0];
}


export function renderSourceRows(options: {
  lines: string[];
  width: number;
  height: number;
  scroll: number;
  theme: Theme;
  highlightRange?: HighlightRange;
  highlighter?: LineHighlighter;
}): string[] {
  const { lines, width, height, scroll, theme, highlightRange, highlighter } =
    options;
  if (lines.length === 0) {
    const empty = createEmptyDiffRow(" No preview available", theme);
    return [...empty.render(width)];
  }
  
  
  const visible = lines.slice(scroll, scroll + scroll + height);
  const rows: string[] = [];

  for (let i = 0; i < visible.length; i++) {
    const lineNum = scroll + i + 1;
    rows.push(
      renderSourceLine(
        visible[i],
        lineNum,
        theme,
        highlightRange,
        width,
        highlighter,
      ),
    );
  }

  return rows;
}