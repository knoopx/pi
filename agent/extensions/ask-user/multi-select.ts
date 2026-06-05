import type { Theme } from "@earendil-works/pi-coding-agent";
import {
  type Component,
  Key,
  type KeybindingsManager,
  matchesKey,
  truncateToWidth,
  wrapTextWithAnsi,
} from "@earendil-works/pi-tui";
import {
  COMMENT_TOGGLE_LABEL,
  VIM_SELECT_DOWN_KEY,
  VIM_SELECT_UP_KEY,
} from "./constants";
import type { QuestionOption, ResolvedShortcut } from "./types";

export function matchesSelectUp(
  data: string,
  keybindings: KeybindingsManager,
): boolean {
  return (
    keybindings.matches(data, "tui.select.up") ||
    matchesKey(data, Key.shift("tab")) ||
    matchesKey(data, VIM_SELECT_UP_KEY)
  );
}

export function matchesSelectDown(
  data: string,
  keybindings: KeybindingsManager,
): boolean {
  return (
    keybindings.matches(data, "tui.select.down") ||
    matchesKey(data, Key.tab) ||
    matchesKey(data, VIM_SELECT_DOWN_KEY)
  );
}

export abstract class BaseSelectList implements Component {
  protected options: QuestionOption[];
  protected allowFreeform: boolean;
  protected allowComment: boolean;
  protected theme: Theme;
  protected keybindings: KeybindingsManager;
  protected commentToggle: ResolvedShortcut;
  protected selectedIndex = 0;
  protected commentEnabled = false;
  protected maxVisibleRows: number;
  protected cachedWidth?: number;
  protected cachedLines?: string[];

  public onCancel?: () => void;
  public onEnterFreeform?: () => void;

  constructor(
    options: QuestionOption[],
    allowFreeform: boolean,
    allowComment: boolean,
    theme: Theme,
    keybindings: KeybindingsManager,
    commentToggle: ResolvedShortcut,
    maxVisibleRows: number,
  ) {
    this.options = options;
    this.allowFreeform = allowFreeform;
    this.allowComment = allowComment;
    this.theme = theme;
    this.keybindings = keybindings;
    this.commentToggle = commentToggle;
    this.maxVisibleRows = maxVisibleRows;
  }

  public isCommentEnabled(): boolean {
    return this.commentEnabled;
  }

  setMaxVisibleRows(rows: number): void {
    const next = Math.max(1, Math.floor(rows));
    if (next !== this.maxVisibleRows) {
      this.maxVisibleRows = next;
      this.invalidate();
    }
  }

  invalidate(): void {
    this.cachedWidth = undefined;
    this.cachedLines = undefined;
  }

  abstract render(width: number): string[];
}

export class MultiSelectList extends BaseSelectList {
  private checked = new Set<number>();

  public onSubmit?: (result: string[]) => void;

  constructor(
    options: QuestionOption[],
    allowFreeform: boolean,
    allowComment: boolean,
    theme: Theme,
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
      10,
    );
  }

  private getItemCount(): number {
    return (
      this.options.length +
      (this.allowComment ? 1 : 0) +
      (this.allowFreeform ? 1 : 0)
    );
  }

  private getCommentToggleIndex(): number | null {
    return this.allowComment ? this.options.length : null;
  }

  private getFreeformIndex(): number {
    return this.options.length + (this.allowComment ? 1 : 0);
  }

  private isCommentToggleRow(index: number): boolean {
    const toggleIndex = this.getCommentToggleIndex();
    return toggleIndex !== null && index === toggleIndex;
  }

  private isFreeformRow(index: number): boolean {
    return this.allowFreeform && index === this.getFreeformIndex();
  }

  private toggle(index: number): void {
    if (index < 0 || index >= this.options.length) return;
    if (this.checked.has(index)) this.checked.delete(index);
    else this.checked.add(index);
  }

  private toggleComment(): void {
    if (!this.allowComment) return;
    this.commentEnabled = !this.commentEnabled;
    this.invalidate();
  }

  private handleInputNavigation(data: string): boolean {
    if (matchesSelectUp(data, this.keybindings)) {
      this.selectedIndex =
        this.selectedIndex === 0
          ? this.getItemCount() - 1
          : this.selectedIndex - 1;
      this.invalidate();
      return true;
    }

    if (matchesSelectDown(data, this.keybindings)) {
      const count = this.getItemCount();
      this.selectedIndex =
        this.selectedIndex === count - 1 ? 0 : this.selectedIndex + 1;
      this.invalidate();
      return true;
    }

    return false;
  }

  private handleInputToggle(data: string): boolean {
    const numMatch = data.match(/^[1-9]$/);
    if (numMatch) {
      const idx = Number.parseInt(numMatch[0], 10) - 1;
      if (idx >= 0 && idx < this.options.length) {
        this.toggle(idx);
        this.selectedIndex = Math.min(idx, this.getItemCount() - 1);
        this.invalidate();
      }
      return true;
    }

    if (matchesKey(data, Key.space)) {
      if (this.isCommentToggleRow(this.selectedIndex)) {
        this.toggleComment();
        return true;
      }
      if (this.isFreeformRow(this.selectedIndex)) {
        this.onEnterFreeform?.();
        return true;
      }
      this.toggle(this.selectedIndex);
      this.invalidate();
      return true;
    }

    return false;
  }

  private handleInputConfirm(data: string): boolean {
    if (!this.keybindings.matches(data, "tui.select.confirm")) return false;

    if (this.isCommentToggleRow(this.selectedIndex)) {
      this.toggleComment();
      return true;
    }
    if (this.isFreeformRow(this.selectedIndex)) {
      this.onEnterFreeform?.();
      return true;
    }

    const selectedTitles = Array.from(this.checked)
      .sort((a, b) => a - b)
      .map((i) => this.options[i]?.title)
      .filter((t): t is string => !!t);

    const fallback = this.options[this.selectedIndex]?.title;
    const result =
      selectedTitles.length > 0 ? selectedTitles : fallback ? [fallback] : [];

    if (result.length > 0) this.onSubmit?.(result);
    else this.onCancel?.();
    return true;
  }

  handleInput(data: string): void {
    if (this.keybindings.matches(data, "tui.select.cancel")) {
      this.onCancel?.();
      return;
    }

    const count = this.getItemCount();
    if (count === 0) {
      this.onCancel?.();
      return;
    }

    if (
      this.allowComment &&
      !this.commentToggle.disabled &&
      this.commentToggle.matches(data)
    ) {
      this.toggleComment();
      return;
    }

    if (this.handleInputNavigation(data)) return;
    if (this.handleInputToggle(data)) return;
    if (this.handleInputConfirm(data)) return;
  }

  private renderCommentToggleBlock(isSelected: boolean, width: number): string[] {
    const theme = this.theme;
    const prefix = isSelected ? theme.fg("accent", "→") : " ";
    const checkbox = this.commentEnabled
      ? theme.fg("success", "[✓]")
      : theme.fg("dim", "[ ]");
    const label = isSelected
      ? theme.fg("accent", theme.bold(COMMENT_TOGGLE_LABEL))
      : theme.fg("text", theme.bold(COMMENT_TOGGLE_LABEL));
    return [truncateToWidth(`${prefix}   ${checkbox} ${label}`, width, "")];
  }

  private renderFreeformBlock(isSelected: boolean, width: number): string[] {
    const theme = this.theme;
    const prefix = isSelected ? theme.fg("accent", "→") : " ";
    const label = theme.fg("text", theme.bold("Type something."));
    const desc = theme.fg("muted", "Enter a custom response");
    const line = `${prefix}   ${label} ${theme.fg("dim", "—")} ${desc}`;
    return [truncateToWidth(line, width, "")];
  }

  private renderOptionBlock(
    i: number,
    isSelected: boolean,
    width: number,
  ): string[] {
    const theme = this.theme;
    const prefix = isSelected ? theme.fg("accent", "→") : " ";
    const option = this.options[i];
    if (!option) return [];

    const checkbox = this.checked.has(i)
      ? theme.fg("success", "[✓]")
      : theme.fg("dim", "[ ]");
    const num = theme.fg("dim", `${i + 1}.`);
    const title = isSelected
      ? theme.fg("accent", theme.bold(option.title))
      : theme.fg("text", theme.bold(option.title));

    const firstLine = `${prefix} ${num} ${checkbox} ${title}`;
    const block: string[] = [truncateToWidth(firstLine, width, "")];

    const indent = "      ";
    const wrapWidth = Math.max(10, width - indent.length);
    const wrapped = wrapTextWithAnsi(option.description, wrapWidth);
    for (const w of wrapped) {
      block.push(truncateToWidth(indent + theme.fg("muted", w), width, ""));
    }

    return block;
  }

  private computeVisibleBlocks(
    blocks: string[][],
    count: number,
    width: number,
  ): string[] {
    const theme = this.theme;
    const maxRows = this.maxVisibleRows;
    const totalRows = blocks.reduce((sum, block) => sum + block.length, 0);

    if (totalRows <= maxRows) {
      return blocks.flat();
    }

    const availableRows = maxRows > 1 ? maxRows - 1 : 1;
    const selectedBlock = blocks[this.selectedIndex] ?? blocks[0] ?? [];
    let lines: string[];

    if (selectedBlock.length >= availableRows) {
      lines = selectedBlock.slice(0, availableRows);
    } else {
      let startIndex = this.selectedIndex;
      let endIndex = this.selectedIndex + 1;
      let usedRows = selectedBlock.length;

      while (true) {
        const nextBlock = blocks[endIndex];
        if (nextBlock && usedRows + nextBlock.length <= availableRows) {
          usedRows += nextBlock.length;
          endIndex += 1;
          continue;
        }

        const previousBlock = blocks[startIndex - 1];
        if (
          previousBlock &&
          usedRows + previousBlock.length <= availableRows
        ) {
          startIndex -= 1;
          usedRows += previousBlock.length;
          continue;
        }

        break;
      }

      lines = blocks.slice(startIndex, endIndex).flat();
    }

    if (maxRows > 1) {
      lines.push(
        theme.fg(
          "dim",
          truncateToWidth(`  (${this.selectedIndex + 1}/${count})`, width, ""),
        ),
      );
    }

    return lines;
  }

  render(width: number): string[] {
    if (this.cachedLines && this.cachedWidth === width) {
      return this.cachedLines;
    }

    const theme = this.theme;
    const count = this.getItemCount();

    if (count === 0) {
      this.cachedLines = [theme.fg("warning", "No options")];
      this.cachedWidth = width;
      return this.cachedLines;
    }

    const blocks: string[][] = [];
    for (let i = 0; i < count; i++) {
      const isSelected = i === this.selectedIndex;
      if (this.isCommentToggleRow(i)) {
        blocks.push(this.renderCommentToggleBlock(isSelected, width));
        continue;
      }
      if (this.isFreeformRow(i)) {
        blocks.push(this.renderFreeformBlock(isSelected, width));
        continue;
      }
      blocks.push(this.renderOptionBlock(i, isSelected, width));
    }

    const lines = this.computeVisibleBlocks(blocks, count, width);
    this.cachedWidth = width;
    this.cachedLines = lines;
    return lines;
  }
}
