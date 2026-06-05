import type { AskMode } from "./types";

/** Snapshot the layout math reads; keeps renderExpandedLayout pure. */
export interface ExpandedLayoutContext {
  mode: AskMode;
  contextIsCollapsible: boolean;
  contextExpanded: boolean;
  getMaxRenderLines: () => number;
  getMinimumModeRows: () => number;
  getPreferredModeRows: () => number;
  getHelpBudget: (bodyCapacity: number, renderedHelpRows: number) => number;
  renderHelpText: (width: number) => string[];
  buildFullContextLines: (width: number) => string[];
  buildPromptLines: (width: number, fullContextLines: string[]) => string[];
  renderModeLines: (width: number, budget: number) => string[];
  renderPromptPane: (
    promptLines: string[],
    budget: number,
    width: number,
  ) => string[];
  limitLines: (
    lines: string[],
    budget: number,
    width: number,
    showOverflowMarker: boolean,
  ) => string[];
  renderTopBorder: (width: number) => string;
  renderBottomBorder: (width: number) => string;
  frameBodyLines: (
    bodyLines: string[],
    width: number,
    innerWidth: number,
  ) => string[];
}

function computeLayoutBudgets(
  ctx: ExpandedLayoutContext,
  contentRows: number,
  promptLinesLength: number,
): {
  promptBudget: number;
  modeBudget: number;
  separatorRows: number;
} {
  let promptBudget = 0;
  let modeBudget = 0;
  let separatorRows = 0;

  if (ctx.mode === "select") {
    separatorRows = contentRows >= 4 ? 1 : 0;
    const promptAndModeRows = Math.max(0, contentRows - separatorRows);
    promptBudget = promptAndModeRows;

    if (promptAndModeRows > 0) {
      const promptMinRows = promptLinesLength > 0 ? 1 : 0;
      const maximumModeRows = Math.max(0, promptAndModeRows - promptMinRows);
      const modeMinRows = Math.min(
        ctx.getMinimumModeRows(),
        maximumModeRows,
      );
      modeBudget = Math.min(ctx.getPreferredModeRows(), maximumModeRows);
      modeBudget = Math.max(modeMinRows, modeBudget);
      promptBudget = promptAndModeRows - modeBudget;

      const usefulPromptTarget =
        ctx.contextIsCollapsible && !ctx.contextExpanded ? 3 : 2;
      const usefulPromptRows = Math.min(
        promptLinesLength,
        promptAndModeRows >= modeMinRows + usefulPromptTarget
          ? usefulPromptTarget
          : promptMinRows,
      );
      if (promptBudget < usefulPromptRows && modeBudget > modeMinRows) {
        const shiftedRows = Math.min(
          usefulPromptRows - promptBudget,
          modeBudget - modeMinRows,
        );
        modeBudget -= shiftedRows;
        promptBudget += shiftedRows;
      }
    }
  } else {
    modeBudget = Math.min(ctx.getPreferredModeRows(), contentRows);
    modeBudget = Math.max(
      Math.min(ctx.getMinimumModeRows(), contentRows),
      modeBudget,
    );
    promptBudget = Math.max(0, contentRows - modeBudget);
    if (promptBudget > 0 && modeBudget > 0) {
      separatorRows = 1;
      promptBudget = Math.max(0, promptBudget - separatorRows);
    }
  }

  return { promptBudget, modeBudget, separatorRows };
}

export function renderExpandedLayout(
  width: number,
  innerWidth: number,
  ctx: ExpandedLayoutContext,
): string[] {
  const maxLines = ctx.getMaxRenderLines();
  if (maxLines <= 1) return [ctx.renderTopBorder(width)];
  if (maxLines === 2)
    return [ctx.renderTopBorder(width), ctx.renderBottomBorder(width)];

  const bodyCapacity = Math.max(0, maxLines - 2);
  const helpFullLines = ctx.renderHelpText(innerWidth);
  const fullContextLines = ctx.buildFullContextLines(innerWidth);
  const promptLines = ctx.buildPromptLines(innerWidth, fullContextLines);
  const helpBudget = ctx.getHelpBudget(bodyCapacity, helpFullLines.length);
  const contentRows = Math.max(0, bodyCapacity - helpBudget);

  const {
    promptBudget: initialPromptBudget,
    modeBudget,
    separatorRows,
  } = computeLayoutBudgets(ctx, contentRows, promptLines.length);
  let promptBudget = initialPromptBudget;

  const modeLines = ctx.renderModeLines(innerWidth, modeBudget);
  if (modeLines.length < modeBudget) {
    // The mode section rendered fewer rows than its budget (empty select
    // list, or a freeform/comment at minimum rows): hand the unused rows
    // back to the prompt pane.
    promptBudget += modeBudget - modeLines.length;
  }

  const promptPaneLines = ctx.renderPromptPane(
    promptLines,
    promptBudget,
    innerWidth,
  );
  const helpLines = ctx.limitLines(
    helpFullLines,
    helpBudget,
    innerWidth,
    false,
  );
  const bodyLines = [
    ...promptPaneLines,
    ...(separatorRows > 0 &&
    promptPaneLines.length > 0 &&
    modeLines.length > 0
      ? [""]
      : []),
    ...modeLines,
    ...helpLines,
  ];

  return ctx.frameBodyLines(
    bodyLines.slice(0, bodyCapacity),
    width,
    innerWidth,
  );
}
