import type { Theme } from "@earendil-works/pi-coding-agent";
import { getMarkdownTheme } from "@earendil-works/pi-coding-agent";
import {
  decodeKittyPrintable,
  fuzzyFilter,
  Key,
  type KeybindingsManager,
  type MarkdownTheme,
  matchesKey,
  truncateToWidth,
} from "@earendil-works/pi-tui";
import {
  SINGLE_SELECT_SPLIT_PANE_LEFT_MIN_WIDTH,
  SINGLE_SELECT_SPLIT_PANE_MIN_WIDTH,
  SINGLE_SELECT_SPLIT_PANE_RIGHT_MIN_WIDTH,
  SINGLE_SELECT_SPLIT_PANE_SEPARATOR,
} from "./constants";
import {
  BaseSelectList,
  matchesSelectDown,
  matchesSelectUp,
} from "./multi-select";
import { buildPreviewLines } from "./preview";
import { wrapText } from "./text-utils";
import type {
  AnnotatedRow,
  AskSingleSelectLayout,
  ItemBlock,
  ListItem,
  QuestionOption,
  RenderSingleSelectRowsParams,
  ResolvedShortcut,
} from "./types";

function padLine(prefix: string, content: string): string {
  return `${prefix}${content}`.trimEnd();
}

function buildItemBlocks(
  options: QuestionOption[],
  width: number,
  allowFreeform: boolean,
  allowComment: boolean,
  commentEnabled: boolean,
  selectedIndex: number,
  hideDescriptions = false,
): ItemBlock[] {
  const normalizedWidth = Math.max(12, width);
  const freeformLabel = "Type something. — Enter a custom response";
  const commentToggleLabel = `${commentEnabled ? "[✓]" : "[ ]"} Add extra context after selection`;
  const allItems: ListItem[] = options.map((option) => ({
    type: "option",
    option,
  }));
  if (allowComment) {
    allItems.push({
      type: "comment-toggle",
      option: { title: commentToggleLabel },
    });
  }
  if (allowFreeform) {
    allItems.push({ type: "freeform", option: { title: freeformLabel } });
  }

  return allItems.map((item, itemIndex) => {
    const pointer = itemIndex === selectedIndex ? "→" : " ";
    const lines: string[] = [];

    if (item.type === "comment-toggle" || item.type === "freeform") {
      const prefix = `${pointer}   `;
      const wrapped = wrapText(
        item.option.title,
        Math.max(8, normalizedWidth - prefix.length),
      );
      wrapped.forEach((line, lineIndex) => {
        lines.push(
          padLine(lineIndex === 0 ? prefix : " ".repeat(prefix.length), line),
        );
      });
      return { itemIndex, lines };
    }

    const numberPrefix = `${pointer} ${itemIndex + 1}. `;
    const continuationPrefix = " ".repeat(numberPrefix.length);
    const titleLines = wrapText(
      item.option.title,
      Math.max(8, normalizedWidth - numberPrefix.length),
    );
    titleLines.forEach((line, lineIndex) => {
      lines.push(
        padLine(lineIndex === 0 ? numberPrefix : continuationPrefix, line),
      );
    });

    if (item.option.description && !hideDescriptions) {
      const descriptionPrefix = "      ";
      const descriptionLines = wrapText(
        item.option.description,
        Math.max(8, normalizedWidth - descriptionPrefix.length),
      );
      descriptionLines.forEach((line) => {
        lines.push(padLine(descriptionPrefix, line));
      });
    }

    return { itemIndex, lines };
  });
}

function flatten(blocks: ItemBlock[], selectedIndex: number): AnnotatedRow[] {
  return blocks.flatMap((block) =>
    block.lines.map((line) => ({
      line,
      selected: block.itemIndex === selectedIndex,
    })),
  );
}

function selectScrollWindow({
  blocks,
  selectedIndex,
  initialUsedRows,
  availableRows,
  safeMaxRows,
  indicator,
}: {
  blocks: ItemBlock[];
  selectedIndex: number;
  initialUsedRows: number;
  availableRows: number;
  safeMaxRows: number;
  indicator: string;
}): AnnotatedRow[] {
  let start = selectedIndex;
  let end = selectedIndex + 1;
  let usedRows = initialUsedRows;

  while (true) {
    const nextBlock = end < blocks.length ? blocks[end] : undefined;
    const nextCanFit =
      nextBlock !== undefined &&
      usedRows + nextBlock.lines.length <= availableRows;
    if (nextCanFit) {
      usedRows += nextBlock.lines.length;
      end += 1;
      continue;
    }

    const prevIndex = start > 0 ? start - 1 : -1;
    const prevBlock = prevIndex >= 0 ? blocks[prevIndex] : undefined;
    const prevCanFit =
      prevBlock !== undefined &&
      usedRows + prevBlock.lines.length <= availableRows;
    if (prevCanFit) {
      start -= 1;
      const startBlock = blocks[start];
      if (startBlock !== undefined) {
        usedRows += startBlock.lines.length;
      }
      continue;
    }

    break;
  }

  const visible = flatten(blocks.slice(start, end), selectedIndex);
  visible.push({ line: indicator, selected: false });
  return visible.slice(0, safeMaxRows);
}

function renderSingleSelectRows({
  options,
  selectedIndex,
  width,
  allowFreeform,
  allowComment = false,
  commentEnabled = false,
  maxRows,
  hideDescriptions,
}: RenderSingleSelectRowsParams): AnnotatedRow[] {
  const itemCount =
    options.length + (allowComment ? 1 : 0) + (allowFreeform ? 1 : 0);
  const blocks = buildItemBlocks(
    options,
    width,
    allowFreeform,
    allowComment,
    commentEnabled,
    selectedIndex,
    hideDescriptions,
  );
  const allRows = flatten(blocks, selectedIndex);

  if (
    !Number.isFinite(maxRows) ||
    !maxRows ||
    maxRows <= 0 ||
    allRows.length <= maxRows
  ) {
    return allRows;
  }

  const safeMaxRows = Math.max(1, Math.floor(maxRows));
  const selectedBlock = blocks[selectedIndex] ?? blocks[0];
  if (!selectedBlock) return [];

  const indicator = `  (${selectedIndex + 1}/${itemCount})`;
  const availableRows = safeMaxRows > 1 ? safeMaxRows - 1 : 1;

  if (selectedBlock.lines.length >= availableRows) {
    const visible = selectedBlock.lines.slice(0, availableRows).map((line) => ({
      line,
      selected: true,
    }));
    if (safeMaxRows > 1) visible.push({ line: indicator, selected: false });
    return visible.slice(0, safeMaxRows);
  }

  return selectScrollWindow({
    blocks,
    selectedIndex,
    initialUsedRows: selectedBlock.lines.length,
    availableRows,
    safeMaxRows,
    indicator,
  });
}

/**
 * `getMarkdownTheme()` returns a bag of closures that read through a Proxy
 * over the host's theme singleton. The Proxy only throws on property access,
 * not when the bag itself is constructed — so a naive
 * `try { getMarkdownTheme() } catch {}` silently lets a broken bag escape
 * and crashes mid-render the first time pi-tui's Markdown calls
 * `mdTheme.bold(...)`.
 *
 * That broken-bag scenario shows up whenever this extension's bundled copy
 * of `@earendil-works/pi-coding-agent` is a different module instance than
 * the host's — e.g. an older Pi still on the legacy
 * `@mariozechner/pi-coding-agent` scope (≤ 0.73.1) where npm cannot dedupe
 * across scopes, so our copy's theme singleton is never initialised
 * (`globalThis[Symbol.for("@earendil-works/pi-coding-agent:theme")]` is
 * undefined). See https://github.com/edlsh/pi-ask-user/issues/17.
 *
 * Probe `bold("")` to force the Proxy lookup eagerly; on throw, callers
 * fall back to plain `Text` rendering for context blocks.
 */
export function safeMarkdownTheme(): MarkdownTheme | undefined {
  try {
    const md = getMarkdownTheme();
    if (!md) return undefined;
    md.bold("");
    return md;
  } catch {
    return undefined;
  }
}

export class WrappedSingleSelectList extends BaseSelectList {
  private singleSelectLayout: AskSingleSelectLayout;
  private searchQuery = "";

  public onSubmit?: (result: string) => void;

  constructor(
    options: QuestionOption[],
    allowFreeform: boolean,
    allowComment: boolean,
    theme: Theme,
    singleSelectLayout: AskSingleSelectLayout,
    keybindings: KeybindingsManager,
    commentToggle: ResolvedShortcut,
  ) {
    super(
      options,
      allowFreeform,
      allowComment,
      theme,
      keybindings,
      commentToggle,
      12,
    );
    this.singleSelectLayout = singleSelectLayout;
  }

  private getFilteredOptions(): QuestionOption[] {
    return fuzzyFilter(
      this.options,
      this.searchQuery,
      (option) => `${option.title} ${option.description}`,
    );
  }

  private getItemCount(filteredOptions: QuestionOption[]): number {
    return (
      filteredOptions.length +
      (this.allowComment ? 1 : 0) +
      (this.allowFreeform ? 1 : 0)
    );
  }

  private isCommentToggleRow(
    index: number,
    filteredOptions: QuestionOption[],
  ): boolean {
    return this.allowComment && index === filteredOptions.length;
  }

  private isFreeformRow(
    index: number,
    filteredOptions: QuestionOption[],
  ): boolean {
    return (
      this.allowFreeform &&
      index === filteredOptions.length + (this.allowComment ? 1 : 0)
    );
  }

  private toggleComment(): void {
    if (!this.allowComment) return;
    this.commentEnabled = !this.commentEnabled;
    this.invalidate();
  }

  private setSearchQuery(query: string): void {
    this.searchQuery = query;
    this.selectedIndex = 0;
    this.invalidate();
  }

  private popSearchCharacter(): void {
    if (!this.searchQuery) return;
    const characters = [...this.searchQuery];
    characters.pop();
    this.setSearchQuery(characters.join(""));
  }

  private getPrintableInput(data: string): string | null {
    const kittyPrintable = decodeKittyPrintable(data);
    if (kittyPrintable !== undefined) return kittyPrintable;

    const characters = [...data];
    if (characters.length !== 1) return null;

    const [character] = characters;
    if (!character) return null;

    const code = character.charCodeAt(0);
    if (code < 32 || code === 0x7f || (code >= 0x80 && code <= 0x9f)) {
      return null;
    }

    return character;
  }

  private styleListLine(
    line: string,
    width: number,
    isSelected: boolean,
  ): string {
    const trimmed = line.trim();

    if (trimmed.startsWith("(")) {
      return truncateToWidth(this.theme.fg("dim", line), width, "");
    }

    if (isSelected) {
      return truncateToWidth(
        this.theme.fg("accent", this.theme.bold(line)),
        width,
        "",
      );
    }

    if (line.startsWith("      ")) {
      return truncateToWidth(this.theme.fg("muted", line), width, "");
    }

    if (line.startsWith("→")) {
      return truncateToWidth(
        this.theme.fg("accent", this.theme.bold(line)),
        width,
        "",
      );
    }

    return truncateToWidth(this.theme.fg("text", line), width, "");
  }

  private getSplitPaneWidths(
    width: number,
  ): { left: number; right: number } | null {
    if (this.singleSelectLayout === "list") return null;
    if (width < SINGLE_SELECT_SPLIT_PANE_MIN_WIDTH) return null;

    const availableWidth = width - SINGLE_SELECT_SPLIT_PANE_SEPARATOR.length;
    if (
      availableWidth <
      SINGLE_SELECT_SPLIT_PANE_LEFT_MIN_WIDTH +
        SINGLE_SELECT_SPLIT_PANE_RIGHT_MIN_WIDTH
    ) {
      return null;
    }

    const preferredLeftWidth = Math.floor(availableWidth * 0.42);
    const left = Math.max(
      SINGLE_SELECT_SPLIT_PANE_LEFT_MIN_WIDTH,
      Math.min(
        preferredLeftWidth,
        availableWidth - SINGLE_SELECT_SPLIT_PANE_RIGHT_MIN_WIDTH,
      ),
    );
    const right = availableWidth - left;

    if (right < SINGLE_SELECT_SPLIT_PANE_RIGHT_MIN_WIDTH) return null;
    return { left, right };
  }

  private buildListLines(
    width: number,
    filteredOptions: QuestionOption[],
    hideDescriptions = false,
  ): string[] {
    const lines: string[] = [];
    const count = this.getItemCount(filteredOptions);
    const searchValue = this.searchQuery
      ? this.theme.fg("text", this.searchQuery)
      : this.theme.fg("dim", "type to filter");
    lines.push(
      truncateToWidth(
        `${this.theme.fg("accent", "Filter:")} ${searchValue}`,
        width,
        "",
      ),
    );

    if (this.searchQuery && filteredOptions.length === 0) {
      lines.push(
        truncateToWidth(
          this.theme.fg("warning", "No matching options"),
          width,
          "",
        ),
      );
    }

    if (count === 0) {
      if (!this.searchQuery) {
        lines.push(
          truncateToWidth(this.theme.fg("warning", "No options"), width, ""),
        );
      }
      return lines.slice(0, this.maxVisibleRows);
    }

    const maxRows = Math.max(1, this.maxVisibleRows - lines.length);
    const optionRows = renderSingleSelectRows({
      options: filteredOptions,
      selectedIndex: this.selectedIndex,
      width,
      allowFreeform: this.allowFreeform,
      allowComment: this.allowComment,
      commentEnabled: this.commentEnabled,
      maxRows,
      hideDescriptions,
    });
    const optionLines = optionRows.map((row) =>
      this.styleListLine(row.line, width, row.selected),
    );

    lines.push(...optionLines);
    return lines.slice(0, this.maxVisibleRows);
  }

  handleInput(data: string): void {
    if (this.handleSearchEscape(data)) return;
    if (this.keybindings.matches(data, "tui.select.cancel")) {
      this.onCancel?.();
      return;
    }
    if (this.handleContextToggle(data)) return;
    if (this.handleNavigation(data)) return;
    if (this.handleSelectConfirm(data)) return;
    this.handleSearchInput(data);
  }

  private handleSearchEscape(data: string): boolean {
    if (this.searchQuery && matchesKey(data, Key.escape)) {
      this.setSearchQuery("");
      return true;
    }
    return false;
  }

  private handleContextToggle(data: string): boolean {
    if (
      this.allowComment &&
      !this.commentToggle.disabled &&
      this.commentToggle.matches(data)
    ) {
      this.toggleComment();
      return true;
    }
    return false;
  }

  private handleNavigation(data: string): boolean {
    const filteredOptions = this.getFilteredOptions();
    const count = this.getItemCount(filteredOptions);

    if (matchesSelectUp(data, this.keybindings) && count > 0) {
      this.selectedIndex =
        this.selectedIndex === 0 ? count - 1 : this.selectedIndex - 1;
      this.invalidate();
      return true;
    }

    if (matchesSelectDown(data, this.keybindings) && count > 0) {
      this.selectedIndex =
        this.selectedIndex === count - 1 ? 0 : this.selectedIndex + 1;
      this.invalidate();
      return true;
    }

    const numMatch = data.match(/^[1-9]$/);
    if (numMatch && filteredOptions.length > 0) {
      const idx = Number.parseInt(numMatch[0], 10) - 1;
      if (idx >= 0 && idx < filteredOptions.length) {
        this.selectedIndex = idx;
        this.invalidate();
        return true;
      }
    }

    return false;
  }

  private handleSelectConfirm(data: string): boolean {
    const filteredOptions = this.getFilteredOptions();
    const count = this.getItemCount(filteredOptions);

    if (
      matchesKey(data, Key.space) &&
      count > 0 &&
      this.isCommentToggleRow(this.selectedIndex, filteredOptions)
    ) {
      this.toggleComment();
      return true;
    }

    if (this.keybindings.matches(data, "tui.select.confirm") && count > 0) {
      if (this.isCommentToggleRow(this.selectedIndex, filteredOptions)) {
        this.toggleComment();
        return true;
      }
      if (this.isFreeformRow(this.selectedIndex, filteredOptions)) {
        this.onEnterFreeform?.();
        return true;
      }

      const result = filteredOptions[this.selectedIndex]?.title;
      if (result) this.onSubmit?.(result);
      else this.onCancel?.();
      return true;
    }

    return false;
  }

  private handleSearchInput(data: string): void {
    if (
      this.keybindings.matches(data, "tui.editor.deleteCharBackward") ||
      matchesKey(data, Key.backspace)
    ) {
      this.popSearchCharacter();
      return;
    }

    const printableInput = this.getPrintableInput(data);
    if (printableInput) {
      this.setSearchQuery(this.searchQuery + printableInput);
    }
  }

  render(width: number): string[] {
    if (this.cachedLines && this.cachedWidth === width) {
      return this.cachedLines;
    }

    const filteredOptions = this.getFilteredOptions();
    const count = this.getItemCount(filteredOptions);
    this.selectedIndex =
      count > 0 ? Math.max(0, Math.min(this.selectedIndex, count - 1)) : 0;

    const splitPane = this.getSplitPaneWidths(width);
    let lines: string[];

    if (!splitPane) {
      lines = this.buildListLines(width, filteredOptions);
    } else {
      const listLines = this.buildListLines(
        splitPane.left,
        filteredOptions,
        true,
      );
      const previewLines = buildPreviewLines(
        splitPane.right,
        filteredOptions,
        this.maxVisibleRows,
        {
          selectedIndex: this.selectedIndex,
          commentEnabled: this.commentEnabled,
          searchQuery: this.searchQuery,
          mdTheme: safeMarkdownTheme(),
          isCommentToggleRow: (index, opts) =>
            this.isCommentToggleRow(index, opts),
          isFreeformRow: (index, opts) => this.isFreeformRow(index, opts),
          dimText: (value) => this.theme.fg("dim", value),
        },
      );
      const rowCount = Math.min(
        this.maxVisibleRows,
        Math.max(listLines.length, previewLines.length),
      );
      const separator = this.theme.fg(
        "dim",
        SINGLE_SELECT_SPLIT_PANE_SEPARATOR,
      );
      lines = Array.from({ length: rowCount }, (_, index) => {
        const left = truncateToWidth(
          listLines[index] ?? "",
          splitPane.left,
          "",
          true,
        );
        const right = truncateToWidth(
          previewLines[index] ?? "",
          splitPane.right,
          "",
        );
        return `${left}${separator}${right}`;
      });
    }

    this.cachedWidth = width;
    this.cachedLines = lines;
    return lines;
  }
}
