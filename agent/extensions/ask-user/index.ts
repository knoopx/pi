import type {
  AgentToolResult,
  ExtensionAPI,
  Theme,
} from "@earendil-works/pi-coding-agent";
import {
  type Component,
  Container,
  CURSOR_MARKER,
  Editor,
  type EditorTheme,
  Key,
  type KeybindingsManager,
  type KeyId,
  Markdown,
  matchesKey,
  Spacer,
  Text,
  type TUI,
  truncateToWidth,
} from "@earendil-works/pi-tui";
import { Type } from "@sinclair/typebox";
import { BoxBorderLine, renderBorderLine } from "./border";
import {
  ASK_MAX_HEIGHT_RATIO,
  ASK_MIN_RENDER_LINES,
  BOX_BORDER_LEFT,
  BOX_BORDER_OVERHEAD,
  BOX_BORDER_RIGHT,
  INLINE_CONTEXT_MAX_ROWS,
  PROMPT_SCROLL_END_KEY,
  PROMPT_SCROLL_HALF_PAGE_DOWN_KEY,
  PROMPT_SCROLL_HALF_PAGE_UP_KEY,
  PROMPT_SCROLL_HOME_KEY,
  PROMPT_SCROLL_PAGE_DOWN_KEY,
  PROMPT_SCROLL_PAGE_UP_KEY,
} from "./constants";
import { executeAskUser } from "./execute";
import {
  getContextToggleKey as resolveContextToggleKey,
  updateHelpText as applyHelpText,
  type HelpTextContext,
} from "./help-text";
import { MultiSelectList } from "./multi-select";
import {
  type ExpandedLayoutContext,
  renderExpandedLayout as renderExpanded,
} from "./render-expanded";
import { renderResult as renderToolResult } from "./render-result";
import { safeMarkdownTheme, WrappedSingleSelectList } from "./single-select";
import type {
  AskMode,
  AskResponse,
  AskSingleSelectLayout,
  AskUIResult,
  AskUserDetails,
  QuestionOption,
  ResolvedAskShortcuts,
  ResolvedShortcut,
} from "./types";


function normalizeOptionalComment(
  text: string | null | undefined,
): string | undefined {
  const trimmed = text?.trim();
  return trimmed ? trimmed : undefined;
}

export function parseBooleanPreference(
  value: string | undefined,
): boolean | undefined {
  if (value === undefined) return undefined;
  switch (value.trim().toLowerCase()) {
    case "1":
    case "true":
    case "yes":
    case "on":
      return true;
    case "0":
    case "false":
    case "no":
    case "off":
      return false;
    default:
      return undefined;
  }
}

export function createFreeformResponse(
  text: string | null | undefined,
): AskResponse | null {
  const trimmed = text?.trim();
  return trimmed ? { kind: "freeform", text: trimmed } : null;
}

function createSelectionResponse(
  selections: string[],
  comment?: string | null,
): AskResponse | null {
  const normalizedSelections = selections
    .map((selection) => selection.trim())
    .filter(Boolean);
  if (normalizedSelections.length === 0) return null;

  const normalizedComment = normalizeOptionalComment(comment);
  return normalizedComment
    ? {
        kind: "selection",
        selections: normalizedSelections,
        comment: normalizedComment,
      }
    : { kind: "selection", selections: normalizedSelections };
}

function createSelectListTheme(theme: Theme) {
  return {
    selectedPrefix: (t: string) => theme.fg("accent", t),
    selectedText: (t: string) => theme.fg("accent", t),
    description: (t: string) => theme.fg("muted", t),
    scrollInfo: (t: string) => theme.fg("dim", t),
    noMatch: (t: string) => theme.fg("warning", t),
  };
}

function createEditorTheme(theme: Theme): EditorTheme {
  return {
    borderColor: (s: string) => theme.fg("accent", s),
    selectList: createSelectListTheme(theme),
  };
}

function resolveLineLimit(
  lines: string[],
  budget: number,
  width: number,
): { safeBudget: number; visible: string[] | null } {
  const safeBudget = Math.max(0, Math.floor(budget));
  if (safeBudget <= 0) return { safeBudget: 0, visible: [] };
  if (lines.length <= safeBudget) {
    return {
      safeBudget,
      visible: lines.map((line) => truncateToWidth(line, width, "", true)),
    };
  }
  return { safeBudget, visible: null };
}

const DISABLED_SHORTCUT: ResolvedShortcut = {
  disabled: true,
  spec: null,
  matches: ((_data: string) => false) as (data: string) => false,
};

const SHORTCUT_DISABLE_VALUES = new Set(["off", "none", "disabled", ""]);

function normalizeShortcutSpec(
  value: string | null | undefined,
): string | null | undefined {
  if (value === undefined) return undefined;
  if (value === null) return null;
  const trimmed = value.trim().toLowerCase();
  if (SHORTCUT_DISABLE_VALUES.has(trimmed)) return null;
  return trimmed;
}

function isValidShortcutSpec(spec: string): boolean {
  
  
  if (!spec) return false;
  if (!/^[a-z0-9+_\-!@#$%^&*()|~`'":;,./<>?[\]{}=\\]+$/i.test(spec))
    return false;
  if (spec.startsWith("+") || spec.endsWith("+")) return false;
  if (spec.includes("++")) return false;
  return true;
}

function buildShortcut(spec: string): ResolvedShortcut {
  return {
    disabled: false,
    spec,
    matches: (data: string) => matchesKey(data, spec as KeyId),
  };
}

export function resolveShortcut(
  paramValue: string | null | undefined,
  envValue: string | undefined,
  defaultSpec: string,
): ResolvedShortcut {
  const candidates: Array<string | null | undefined> = [
    paramValue,
    envValue,
    defaultSpec,
  ];
  for (const raw of candidates) {
    const normalized = normalizeShortcutSpec(raw);
    if (normalized === undefined) continue; 
    if (normalized === null) return DISABLED_SHORTCUT; 
    if (isValidShortcutSpec(normalized)) return buildShortcut(normalized);
    
  }
  return DISABLED_SHORTCUT;
}

function getMaxRenderLinesForRows(rows: number): number {
  const normalizedRows = Number.isFinite(rows)
    ? Math.max(1, Math.floor(rows))
    : 24;
  const availableRows = Math.max(1, normalizedRows - 2);
  const ratioRows = Math.max(
    1,
    Math.floor(normalizedRows * ASK_MAX_HEIGHT_RATIO),
  );
  const minimumRows = Math.min(ASK_MIN_RENDER_LINES, availableRows);
  return Math.min(availableRows, Math.max(minimumRows, ratioRows));
}

export class AskComponent extends Container {
  private question: string;
  private context?: string;
  private options: QuestionOption[];
  private allowMultiple: boolean;
  private allowFreeform: boolean;
  private allowComment: boolean;
  private singleSelectLayout: AskSingleSelectLayout;
  private tui: TUI;
  private theme: Theme;
  private keybindings: KeybindingsManager;
  private shortcuts: ResolvedAskShortcuts;
  private onDone: (result: AskUIResult | null) => void;

  private mode: AskMode = "select";
  private pendingSelections: string[] = [];
  private freeformDraft = "";
  private commentDraft = "";
  private promptScrollOffset = 0;
  private promptMaxScrollOffset = 0;
  private promptViewportRows = 0;
  private contextIsCollapsible = false;
  private contextExpanded = false;

  private titleText: Text;
  private questionText: Text;
  private contextComponent?: Component;
  private modeContainer: Container;
  private helpText: Text;

  private singleSelectList?: WrappedSingleSelectList;
  private multiSelectList?: MultiSelectList;
  private editor?: Editor;

  
  private _focused = false;
  get focused(): boolean {
    return this._focused;
  }
  set focused(value: boolean) {
    this._focused = value;
    if (this.editor && (this.mode === "freeform" || this.mode === "comment")) {
      this.editor.focused = value;
    }
  }

  constructor(
    question: string,
    context: string | undefined,
    options: QuestionOption[],
    allowMultiple: boolean,
    allowFreeform: boolean,
    allowComment: boolean,
    singleSelectLayout: AskSingleSelectLayout,
    tui: TUI,
    theme: Theme,
    keybindings: KeybindingsManager,
    shortcuts: ResolvedAskShortcuts,
    onDone: (result: AskUIResult | null) => void,
  ) {
    super();

    this.question = question;
    this.context = context;
    this.options = options;
    this.allowMultiple = allowMultiple;
    this.allowFreeform = allowFreeform;
    this.allowComment = allowComment;
    this.singleSelectLayout = singleSelectLayout;
    this.tui = tui;
    this.theme = theme;
    this.keybindings = keybindings;
    this.shortcuts = shortcuts;
    this.onDone = onDone;

    this.addChild(
      new BoxBorderLine(
        (s: string) => theme.fg("accent", s),
        true,
      ),
    );
    this.addChild(new Spacer(1));

    this.titleText = new Text("", 1, 0);
    this.addChild(this.titleText);
    this.addChild(new Spacer(1));

    this.questionText = new Text("", 1, 0);
    this.addChild(this.questionText);

    if (this.context) {
      this.addChild(new Spacer(1));
      const mdTheme = safeMarkdownTheme();
      if (mdTheme) {
        this.contextComponent = new Markdown("", 1, 0, mdTheme);
      } else {
        this.contextComponent = new Text("", 1, 0);
      }
      this.addChild(this.contextComponent);
    }

    this.addChild(new Spacer(1));

    this.modeContainer = new Container();
    this.addChild(this.modeContainer);

    this.addChild(new Spacer(1));
    this.helpText = new Text("", 1, 0);
    this.addChild(this.helpText);

    this.addChild(new Spacer(1));
    this.addChild(
      new BoxBorderLine(
        (s: string) => theme.fg("accent", s),
        false,
      ),
    );

    this.updateStaticText();
    this.showSelectMode();
  }

  override invalidate(): void {
    super.invalidate();
    this.updateStaticText();
    this.updateHelpText();
  }

  override render(width: number): string[] {
    const innerWidth = Math.max(1, width - BOX_BORDER_OVERHEAD);

    if (this.mode === "select" && !this.allowMultiple) {
      this.ensureSingleSelectList().setMaxVisibleRows(12);
    }

    return this.renderInlineLayout(width, innerWidth);
  }

  private renderInlineLayout(width: number, innerWidth: number): string[] {
    const fullContextLines = this.buildFullContextLines(innerWidth);
    this.setContextIsCollapsible(
      fullContextLines.length > INLINE_CONTEXT_MAX_ROWS,
    );
    if (this.contextExpanded) {
      return this.renderExpandedLayout(width, innerWidth);
    }
    const bodyLines = [
      ...this.buildPromptLines(innerWidth, fullContextLines),
      "",
      ...this.modeContainer.render(innerWidth),
      "",
      ...this.helpText.render(innerWidth),
    ];
    return this.frameBodyLines(bodyLines, width, innerWidth);
  }

  private getMaxRenderLines(): number {
    const rows = Number.isFinite(this.tui.terminal.rows)
      ? Math.floor(this.tui.terminal.rows)
      : 24;
    return getMaxRenderLinesForRows(rows);
  }

  private renderExpandedLayout(width: number, innerWidth: number): string[] {
    return renderExpanded(width, innerWidth, this.expandedLayoutContext());
  }

  
  private expandedLayoutContext(): ExpandedLayoutContext {
    return {
      mode: this.mode,
      contextIsCollapsible: this.contextIsCollapsible,
      contextExpanded: this.contextExpanded,
      getMaxRenderLines: () => this.getMaxRenderLines(),
      getMinimumModeRows: () => this.getMinimumModeRows(),
      getPreferredModeRows: () => this.getPreferredModeRows(),
      getHelpBudget: (bodyCapacity, renderedHelpRows) =>
        this.getHelpBudget(bodyCapacity, renderedHelpRows),
      renderHelpText: (w) => [...this.helpText.render(w)],
      buildFullContextLines: (w) => this.buildFullContextLines(w),
      buildPromptLines: (w, fullContextLines) =>
        this.buildPromptLines(w, fullContextLines),
      renderModeLines: (w, budget) => this.renderModeLines(w, budget),
      renderPromptPane: (promptLines, budget, w) =>
        this.renderPromptPane(promptLines, budget, w),
      limitLines: (lines, budget, w, showOverflowMarker) =>
        this.limitLines(lines, budget, w, showOverflowMarker),
      renderTopBorder: (w) => this.renderTopBorder(w),
      renderBottomBorder: (w) => this.renderBottomBorder(w),
      frameBodyLines: (bodyLines, w, innerW) =>
        this.frameBodyLines(bodyLines, w, innerW),
    };
  }

  private buildQuestionLines(width: number): string[] {
    return [...this.questionText.render(width)];
  }

  private buildFullContextLines(width: number): string[] {
    if (!this.contextComponent) return [];
    return [...this.contextComponent.render(width)];
  }

  private setContextIsCollapsible(value: boolean): void {
    if (this.contextIsCollapsible === value) return;
    this.contextIsCollapsible = value;
    if (!value) this.contextExpanded = false;
    this.updateHelpText();
  }

  private getContextToggleKey(): string {
    return resolveContextToggleKey(this.shortcuts);
  }

  private buildContextDisplayLines(
    fullContextLines: string[],
    width: number,
  ): string[] {
    if (fullContextLines.length === 0) return [];
    if (!this.contextIsCollapsible || this.contextExpanded)
      return fullContextLines;
    const label = `Context (${fullContextLines.length} lines) — ${this.getContextToggleKey()} expand`;
    return [truncateToWidth(this.theme.fg("dim", label), width, "")];
  }

  private buildPromptLines(
    width: number,
    fullContextLines: string[],
  ): string[] {
    const questionLines = this.buildQuestionLines(width);
    const contextLines = this.buildContextDisplayLines(fullContextLines, width);
    const contextSeparator =
      this.contextIsCollapsible && !this.contextExpanded ? [] : [""];
    return [
      ...questionLines,
      ...(contextLines.length > 0
        ? [...contextSeparator, ...contextLines]
        : []),
    ];
  }

  private getHelpBudget(
    bodyCapacity: number,
    renderedHelpRows: number,
  ): number {
    if (renderedHelpRows <= 0 || bodyCapacity <= 0) return 0;
    if (bodyCapacity >= 12) return Math.min(2, renderedHelpRows);
    return 1;
  }

  private getMinimumModeRows(): number {
    if (this.mode === "freeform") return 5;
    if (this.mode === "comment") return 6;
    return 3;
  }

  private getPreferredModeRows(): number {
    if (this.mode === "freeform") return 10;
    if (this.mode === "comment") return 11;
    return 8;
  }

  private renderModeLines(width: number, budget: number): string[] {
    const safeBudget = Math.max(0, Math.floor(budget));
    if (safeBudget <= 0) return [];

    if (this.mode === "select") {
      if (this.allowMultiple) {
        this.ensureMultiSelectList().setMaxVisibleRows(Math.max(1, safeBudget));
      } else {
        this.ensureSingleSelectList().setMaxVisibleRows(
          Math.max(1, safeBudget),
        );
      }
      return this.limitLines(
        [...this.modeContainer.render(width)],
        safeBudget,
        width,
        true,
      );
    }

    return this.renderEditorModeLines(width, safeBudget);
  }

  private renderEditorModeLines(width: number, budget: number): string[] {
    const headerLines = this.buildEditorModeHeaderLines(width);
    const minimumEditorRows = Math.min(3, budget);
    const headerBudget = Math.max(0, budget - minimumEditorRows);
    const visibleHeaderLines = this.limitLines(
      headerLines,
      headerBudget,
      width,
      true,
    );
    const editorBudget = Math.max(0, budget - visibleHeaderLines.length);

    return [
      ...visibleHeaderLines,
      ...this.limitEditorLines(
        this.ensureEditor().render(width),
        editorBudget,
        width,
      ),
    ];
  }

  private buildEditorModeHeaderLines(width: number): string[] {
    if (this.mode === "comment") {
      const selectedLabel =
        this.pendingSelections.length === 1
          ? "Selected option:"
          : "Selected options:";
      return [
        ...new Text(
          this.theme.fg("accent", this.theme.bold(selectedLabel)),
          1,
          0,
        ).render(width),
        ...new Text(
          this.theme.fg("text", this.pendingSelections.join(", ")),
          1,
          0,
        ).render(width),
        "",
      ];
    }

    return [
      ...new Text(
        this.theme.fg("accent", this.theme.bold("Custom response")),
        1,
        0,
      ).render(width),
      "",
    ];
  }

  private limitEditorLines(
    lines: string[],
    budget: number,
    width: number,
  ): string[] {
    const { safeBudget, visible } = resolveLineLimit(lines, budget, width);
    if (visible !== null) return visible;
    if (safeBudget === 1) return [this.theme.fg("dim", "…")];

    const topBorder = truncateToWidth(lines[0] ?? "", width, "", true);
    const bottomBorder = truncateToWidth(
      lines[lines.length - 1] ?? "",
      width,
      "",
      true,
    );
    if (safeBudget === 2) return [topBorder, bottomBorder];

    const contentLines = lines.slice(1, -1);
    const contentBudget = safeBudget - 2;
    
    
    
    const cursorLineIndex = contentLines.findIndex(
      (line) => line.includes(CURSOR_MARKER) || line.includes("\x1b[7m"),
    );
    const maxStart = Math.max(0, contentLines.length - contentBudget);
    const start =
      cursorLineIndex >= 0
        ? Math.max(0, Math.min(cursorLineIndex - contentBudget + 1, maxStart))
        : maxStart;
    const visibleContentLines = contentLines.slice(
      start,
      start + contentBudget,
    );
    const markedContentLines = this.applyPromptOverflowMarkers(
      visibleContentLines,
      width,
      start > 0,
      start + contentBudget < contentLines.length,
    );

    return [topBorder, ...markedContentLines, bottomBorder];
  }

  private renderPromptPane(
    promptLines: string[],
    budget: number,
    width: number,
  ): string[] {
    const viewportRows = Math.max(0, Math.floor(budget));
    this.promptViewportRows = viewportRows;

    if (viewportRows <= 0 || promptLines.length === 0) {
      this.promptMaxScrollOffset = 0;
      this.promptScrollOffset = 0;
      return [];
    }

    this.promptMaxScrollOffset = Math.max(0, promptLines.length - viewportRows);
    this.promptScrollOffset = Math.max(
      0,
      Math.min(this.promptScrollOffset, this.promptMaxScrollOffset),
    );

    const visibleLines = promptLines.slice(
      this.promptScrollOffset,
      this.promptScrollOffset + viewportRows,
    );
    const hasHiddenAbove = this.promptScrollOffset > 0;
    const hasHiddenBelow =
      this.promptScrollOffset + viewportRows < promptLines.length;
    return this.applyPromptOverflowMarkers(
      visibleLines,
      width,
      hasHiddenAbove,
      hasHiddenBelow,
    );
  }

  private applyPromptOverflowMarkers(
    lines: string[],
    width: number,
    hasHiddenAbove: boolean,
    hasHiddenBelow: boolean,
  ): string[] {
    if (lines.length === 0) return lines;

    const marked = [...lines];
    if (hasHiddenAbove && hasHiddenBelow && marked.length === 1) {
      marked[0] = this.addPromptOverflowMarker(marked[0] ?? "", "↕", width);
      return marked;
    }

    if (hasHiddenAbove) {
      marked[0] = this.addPromptOverflowMarker(marked[0] ?? "", "↑", width);
    }
    if (hasHiddenBelow) {
      const lastIndex = marked.length - 1;
      marked[lastIndex] = this.addPromptOverflowMarker(
        marked[lastIndex] ?? "",
        "↓",
        width,
      );
    }
    return marked;
  }

  private addPromptOverflowMarker(
    line: string,
    marker: string,
    width: number,
  ): string {
    return truncateToWidth(
      `${this.theme.fg("dim", marker)} ${line}`,
      width,
      "",
      true,
    );
  }

  private limitLines(
    lines: string[],
    budget: number,
    width: number,
    showOverflowMarker: boolean,
  ): string[] {
    const { safeBudget, visible } = resolveLineLimit(lines, budget, width);
    if (visible !== null) return visible;
    if (!showOverflowMarker) {
      return lines
        .slice(0, safeBudget)
        .map((line) => truncateToWidth(line, width, "", true));
    }
    if (safeBudget === 1) return [this.theme.fg("dim", "…")];
    return [
      ...lines
        .slice(0, safeBudget - 1)
        .map((line) => truncateToWidth(line, width, "", true)),
      this.theme.fg("dim", "…"),
    ];
  }

  private renderTopBorder(width: number): string {
    return (
      renderBorderLine(
        width,
        (s: string) => this.theme.fg("accent", s),
        true,
      )[0] ?? ""
    );
  }

  private renderBottomBorder(width: number): string {
    return (
      renderBorderLine(
        width,
        (s: string) => this.theme.fg("accent", s),
        false,
      )[0] ?? ""
    );
  }

  private frameBodyLines(
    bodyLines: string[],
    width: number,
    innerWidth: number,
  ): string[] {
    const borderColor = (s: string) => this.theme.fg("accent", s);
    return [
      this.renderTopBorder(width),
      ...bodyLines.map((line) => {
        const padded = truncateToWidth(line, innerWidth, "", true);
        return `${borderColor(BOX_BORDER_LEFT)}${padded}${borderColor(BOX_BORDER_RIGHT)}`;
      }),
      this.renderBottomBorder(width),
    ];
  }

  private updateStaticText(): void {
    const theme = this.theme;
    const title = this.mode === "comment" ? "Optional comment" : "Question";
    this.titleText.setText(theme.fg("accent", theme.bold(title)));
    this.questionText.setText(theme.fg("text", theme.bold(this.question)));
    if (this.contextComponent && this.context) {
      if (this.contextComponent instanceof Markdown) {
        (this.contextComponent as Markdown).setText(
          `**Context:**\n${this.context}`,
        );
      } else {
        (this.contextComponent as Text).setText(
          `${theme.fg("accent", theme.bold("Context:"))}\n${theme.fg("dim", this.context)}`,
        );
      }
    }
  }

  private updateHelpText(): void {
    applyHelpText(this.helpTextContext(), (text) =>
      this.helpText.setText(text),
    );
  }

  
  private helpTextContext(): HelpTextContext {
    return {
      theme: this.theme,
      keybindings: this.keybindings,
      mode: this.mode,
      allowMultiple: this.allowMultiple,
      allowComment: this.allowComment,
      contextIsCollapsible: this.contextIsCollapsible,
      contextExpanded: this.contextExpanded,
      commentToggle: this.shortcuts.commentToggle,
      contextToggleKey: this.getContextToggleKey(),
    };
  }

  private ensureSingleSelectList(): WrappedSingleSelectList {
    if (this.singleSelectList) return this.singleSelectList;

    const list = new WrappedSingleSelectList(
      this.options,
      this.allowFreeform,
      this.allowComment,
      this.theme,
      this.singleSelectLayout,
      this.keybindings,
      this.shortcuts.commentToggle,
    );
    list.onSubmit = (result) =>
      this.handleSelectionSubmit([result], list.isCommentEnabled());
    list.onCancel = () => this.onDone(null);
    list.onEnterFreeform = () => this.showFreeformMode();

    this.singleSelectList = list;
    return list;
  }

  private ensureMultiSelectList(): MultiSelectList {
    if (this.multiSelectList) return this.multiSelectList;

    const list = new MultiSelectList(
      this.options,
      this.allowFreeform,
      this.allowComment,
      this.theme,
      this.keybindings,
      this.shortcuts.commentToggle,
    );
    list.onCancel = () => this.onDone(null);
    list.onSubmit = (result) =>
      this.handleSelectionSubmit(result, list.isCommentEnabled());
    list.onEnterFreeform = () => this.showFreeformMode();

    this.multiSelectList = list;
    return list;
  }

  private ensureEditor(): Editor {
    if (this.editor) return this.editor;
    const editor = new Editor(this.tui, createEditorTheme(this.theme));
    editor.disableSubmit = false;
    editor.onSubmit = (text: string) => {
      this.handleEditorSubmit(text);
    };
    this.editor = editor;
    return editor;
  }

  private saveEditorDraft(): void {
    if (!this.editor) return;
    const currentText = this.editor.getText();
    if (this.mode === "freeform") {
      this.freeformDraft = currentText;
    } else if (this.mode === "comment") {
      this.commentDraft = currentText;
    }
  }

  private setEditorText(text: string): void {
    this.ensureEditor().setText(text);
  }

  private handleSelectionSubmit(
    selections: string[],
    wantsComment: boolean,
  ): void {
    if (this.allowComment && wantsComment) {
      this.pendingSelections = selections;
      this.commentDraft = "";
      this.showCommentMode();
      return;
    }

    this.onDone(createSelectionResponse(selections));
  }

  private handleEditorSubmit(text: string): void {
    if (this.mode === "freeform") {
      this.onDone(createFreeformResponse(text));
      return;
    }

    if (this.mode === "comment") {
      this.commentDraft = text;
      this.onDone(createSelectionResponse(this.pendingSelections, text));
    }
  }

  private showSelectMode(): void {
    if (this.mode === "freeform" || this.mode === "comment") {
      this.saveEditorDraft();
    }

    this.mode = "select";
    this.pendingSelections = [];
    this.modeContainer.clear();

    if (this.allowMultiple) {
      this.modeContainer.addChild(this.ensureMultiSelectList());
    } else {
      this.modeContainer.addChild(this.ensureSingleSelectList());
    }

    this.updateHelpText();
    this.invalidate();
    this.tui.requestRender();
  }

  private attachEditorWithLabels(labels: Component[], editor: Editor): void {
    for (const label of labels) {
      this.modeContainer.addChild(label);
    }
    this.modeContainer.addChild(new Spacer(1));
    this.modeContainer.addChild(editor);
    this.updateHelpText();
    this.invalidate();
    this.tui.requestRender();
  }

  private showFreeformMode(): void {
    if (this.mode === "comment") {
      this.saveEditorDraft();
    }

    this.mode = "freeform";
    this.modeContainer.clear();

    const editor = this.ensureEditor();
    this.setEditorText(this.freeformDraft);
    editor.focused = this._focused;

    this.attachEditorWithLabels(
      [
        new Text(
          this.theme.fg("accent", this.theme.bold("Custom response")),
          1,
          0,
        ),
      ],
      editor,
    );
  }

  private showCommentMode(): void {
    if (this.mode === "freeform") {
      this.saveEditorDraft();
    }

    this.mode = "comment";
    this.modeContainer.clear();

    const editor = this.ensureEditor();
    this.setEditorText(this.commentDraft);
    editor.focused = this._focused;

    const selectedLabel =
      this.pendingSelections.length === 1
        ? "Selected option:"
        : "Selected options:";
    this.attachEditorWithLabels(
      [
        new Text(this.theme.fg("accent", this.theme.bold(selectedLabel)), 1, 0),
        new Text(
          this.theme.fg("text", this.pendingSelections.join(", ")),
          1,
          0,
        ),
      ],
      editor,
    );
  }

  private toggleContext(): boolean {
    if (this.mode !== "select" || !this.contextIsCollapsible) return false;
    this.contextExpanded = !this.contextExpanded;
    this.promptScrollOffset = 0;
    this.invalidate();
    this.tui.requestRender();
    return true;
  }

  private setPromptScrollOffset(nextOffset: number): boolean {
    if (!this.contextExpanded) return false;
    if (this.promptMaxScrollOffset <= 0) return false;
    const clamped = Math.max(
      0,
      Math.min(Math.floor(nextOffset), this.promptMaxScrollOffset),
    );
    const changed = clamped !== this.promptScrollOffset;
    this.promptScrollOffset = clamped;
    return changed;
  }

  private handlePromptScrollInput(data: string): boolean {
    if (!this.contextExpanded) return false;
    if (this.promptMaxScrollOffset <= 0) return false;
    
    
    
    if (this.mode !== "select") return false;

    const pageRows = Math.max(1, this.promptViewportRows - 1);
    const halfPageRows = Math.max(1, Math.floor(this.promptViewportRows / 2));
    let handled = false;

    if (matchesKey(data, PROMPT_SCROLL_PAGE_UP_KEY)) {
      handled = true;
      this.setPromptScrollOffset(this.promptScrollOffset - pageRows);
    } else if (matchesKey(data, PROMPT_SCROLL_PAGE_DOWN_KEY)) {
      handled = true;
      this.setPromptScrollOffset(this.promptScrollOffset + pageRows);
    } else if (matchesKey(data, PROMPT_SCROLL_HOME_KEY)) {
      handled = true;
      this.setPromptScrollOffset(0);
    } else if (matchesKey(data, PROMPT_SCROLL_END_KEY)) {
      handled = true;
      this.setPromptScrollOffset(this.promptMaxScrollOffset);
    } else if (matchesKey(data, PROMPT_SCROLL_HALF_PAGE_UP_KEY)) {
      handled = true;
      this.setPromptScrollOffset(this.promptScrollOffset - halfPageRows);
    } else if (matchesKey(data, PROMPT_SCROLL_HALF_PAGE_DOWN_KEY)) {
      handled = true;
      this.setPromptScrollOffset(this.promptScrollOffset + halfPageRows);
    }

    return handled;
  }

  handleInput(data: string): void {
    if (
      matchesKey(data, this.getContextToggleKey() as KeyId) &&
      this.toggleContext()
    ) {
      return;
    }
    if (this.handlePromptScrollInput(data)) {
      this.tui.requestRender();
      return;
    }
    if (this.mode === "freeform" || this.mode === "comment") {
      if (matchesKey(data, Key.escape)) {
        this.showSelectMode();
        return;
      }

      if (this.keybindings.matches(data, "tui.select.cancel")) {
        this.onDone(null);
        return;
      }

      this.ensureEditor().handleInput(data);
      this.tui.requestRender();
      return;
    }

    if (this.allowMultiple) {
      this.ensureMultiSelectList().handleInput?.(data);
      this.tui.requestRender();
      return;
    }

    this.ensureSingleSelectList().handleInput?.(data);
    this.tui.requestRender();
  }
}


function nonEmptyString(description: string) {
  return Type.String({
    minLength: 1,
    pattern: "^\\s*\\S",
    description,
  });
}

const AskOptionSchema = Type.Object({
  label: nonEmptyString(
    "Short label for this option, returned verbatim as the selected value. " +
      "List the recommended option first and suffix its label with ' (Recommended)'.",
  ),
  description: nonEmptyString(
    "Longer description explaining this option (required, non-empty)",
  ),
});

const AskQuestionSchema = Type.Object({
  id: nonEmptyString(
    "Stable id for this question, echoed verbatim in the answer so the model can map the selection back.",
  ),
  question: nonEmptyString("The question to ask the user"),
  header: nonEmptyString(
    "Short label / context line shown above the question (required, unbounded)",
  ),
  context: nonEmptyString(
    "What task or decision this question is about — the context the user needs to make an informed choice (task description, file being edited, command being run, etc.) (required, non-empty)",
  ),
  options: Type.Array(
    
    
    
    
    
    
    AskOptionSchema,
    {
      minItems: 1,
      description:
        "List of options for the user to choose from (required, at least one; each option needs a label and a description)",
    },
  ),
  allowMultiple: Type.Boolean({
    description:
      "Allow selecting multiple options for this question (required; true only for a genuine multi-select, otherwise false)",
  }),
});

const AskUserParametersSchema = Type.Object({
  questions: Type.Array(AskQuestionSchema, {
    minItems: 1,
    description: "One or more questions to ask the user, answered in order",
  }),
});

export default function (pi: ExtensionAPI) {
  pi.registerTool({
    name: "ask-user",
    label: "Ask User",
    description:
      "Ask the user one or more multiple-choice questions and receive their selections. " +
      "Every field is required (no optional fields): each question carries a stable `id` (echoed in the answer), " +
      "a `question` text, a `header`, a `context`, `options` (at least one; each with a `label` and a `description`), " +
      "and a boolean `allowMultiple`. A call missing any field, a question with no options, or an option missing " +
      "its label/description is rejected with an error. " +
      "Questions are answered in order; each answer returns the selected option labels in `selected` " +
      "and optional freeform text in `custom` (omitted when unused). " +
      "The tool blocks until the user answers; cancellation rides the turn's abort signal only. " +
      "When Telegram is configured (credentials in `~/.pi/agent/auth.json` with `askUser.telegram.enabled` true), " +
      "each question is also forwarded to the configured chat so the user can answer from a phone via " +
      "one-tap option buttons (a tap selects a single option; typing a reply also works); the user can " +
      "still answer in the terminal TUI, and the FIRST answer wins. If Telegram is not configured, " +
      "the tool behaves as before (terminal only). " +
      "Use when the user's intent is ambiguous or a decision requires explicit user input.",
    promptSnippet:
      "Ask the user one or more multiple-choice questions (answered in order) and receive their selections; " +
      "when Telegram is configured, each question is also forwarded to the phone (first answer wins)",
    promptGuidelines: [
      "Use ask-user when the user's intent is ambiguous, when a decision requires explicit user input, or when multiple valid options exist.",
      "Batch related questions into one call when they concern the same decision; they are answered in order.",
      "Fill every required field — `id`, `question`, `header`, `context`, `options` (each option has a non-empty `label` and `description`), and `allowMultiple`; no field is optional and a missing field fails the call.",
      "Give each question a stable `id` and list the recommended option first with its label suffixed ' (Recommended)'.",
      "The result's `answers` array echoes each question's `id` with selected option labels in `selected` and optional freeform text in `custom`.",
      "When Telegram is configured (auth.json creds + askUser.telegram.enabled), each question is also forwarded to the phone; the terminal TUI still works and the first answer wins. Without Telegram, the tool is terminal-only.",
    ],
    
    
    
    executionMode: "sequential",
    parameters: AskUserParametersSchema,

    async execute(_toolCallId, params, signal, onUpdate, ctx) {
      return executeAskUser(pi, ctx, signal, params, onUpdate);
    },

    renderCall(args, theme) {
      const questions = Array.isArray(args.questions) ? args.questions : [];
      let text = theme.fg("toolTitle", theme.bold("ask-user "));
      text += theme.fg("muted", `${questions.length} question(s)`);
      for (const entry of questions) {
        const id = typeof entry?.id === "string" ? entry.id : "?";
        const questionText =
          typeof entry?.question === "string" ? entry.question : "";
        const rawOptions = Array.isArray(entry?.options) ? entry.options : [];
        const multi = entry?.allowMultiple ? " [multi-select]" : "";
        text += `\n  [${id}] ${questionText}${multi}`;
        if (rawOptions.length > 0) {
          const labels = rawOptions.map((o: unknown) => {
            const label = (o as Record<string, unknown> | null)?.label;
            return typeof label === "string" && label.trim()
              ? label.trim()
              : "<invalid>";
          });
          text += theme.fg(
            "dim",
            ` (${rawOptions.length} option(s): ${labels.join(", ")})`,
          );
        }
      }
      return new Text(text, 0, 0);
    },

    renderResult(result, options, theme) {
      return renderToolResult(
        result as AgentToolResult<AskUserDetails>,
        options,
        theme,
      );
    },
  });
}
