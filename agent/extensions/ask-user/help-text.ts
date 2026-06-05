import type { Theme } from "@earendil-works/pi-coding-agent";
import type { Keybinding, KeybindingsManager } from "@earendil-works/pi-tui";
import { CONTEXT_TOGGLE_KEYS } from "./constants";
import type { ResolvedAskShortcuts, ResolvedShortcut } from "./types";

export interface HelpTextContext {
  theme: Theme;
  keybindings: KeybindingsManager;
  mode: "select" | "freeform" | "comment";
  allowMultiple: boolean;
  allowComment: boolean;
  contextIsCollapsible: boolean;
  contextExpanded: boolean;
  commentToggle: ResolvedShortcut;
  contextToggleKey: string;
}

function formatKeyList(keys: string[]): string {
  return keys.join("/");
}

function keybindingHint(
  theme: Theme,
  keybindings: KeybindingsManager,
  keybinding: Keybinding,
  description: string,
): string {
  return `${theme.fg("dim", formatKeyList(keybindings.getKeys(keybinding)))}${theme.fg("muted", ` ${description}`)}`;
}

function literalHint(theme: Theme, key: string, description: string): string {
  return `${theme.fg("dim", key)}${theme.fg("muted", ` ${description}`)}`;
}

function buildHelpText(
  hints: Array<string | null | undefined>,
  theme: Theme,
): string {
  return theme.fg(
    "dim",
    hints.filter((hint): hint is string => !!hint).join(" • "),
  );
}

export function getContextToggleKey(
  shortcuts: ResolvedAskShortcuts,
): string {
  const reserved = new Set(
    [shortcuts.commentToggle]
      .filter((shortcut) => !shortcut.disabled)
      .map((shortcut) => shortcut.spec),
  );
  return CONTEXT_TOGGLE_KEYS.find((key) => !reserved.has(key)) ?? CONTEXT_TOGGLE_KEYS[0];
}

function alternateCancelKeys(keybindings: KeybindingsManager): string[] {
  return keybindings
    .getKeys("tui.select.cancel")
    .filter((key) => key !== "escape" && key !== "esc");
}

function editorModeHints(
  theme: Theme,
  keybindings: KeybindingsManager,
  isComment: boolean,
): Array<string | null> {
  const alternateCancel = alternateCancelKeys(keybindings);
  return [
    keybindingHint(
      theme,
      keybindings,
      "tui.input.submit",
      isComment ? "submit/skip" : "submit",
    ),
    keybindingHint(theme, keybindings, "tui.input.newLine", "newline"),
    literalHint(theme, "esc", "back"),
    alternateCancel.length > 0
      ? literalHint(theme, formatKeyList(alternateCancel), "cancel")
      : null,
  ];
}

function multiSelectHints(
  theme: Theme,
  keybindings: KeybindingsManager,
  commentHint: string | null,
  contextHint: string | null,
  promptScrollHint: string | null,
): Array<string | null> {
  return [
    literalHint(theme, "↑↓", "navigate"),
    literalHint(theme, "space", "toggle"),
    commentHint,
    contextHint,
    promptScrollHint,
    keybindingHint(theme, keybindings, "tui.select.confirm", "submit"),
    keybindingHint(theme, keybindings, "tui.select.cancel", "cancel"),
  ];
}

function singleSelectHints(
  theme: Theme,
  keybindings: KeybindingsManager,
  commentHint: string | null,
  contextHint: string | null,
  promptScrollHint: string | null,
): Array<string | null> {
  const alternateCancel = alternateCancelKeys(keybindings);
  return [
    literalHint(theme, "type", "filter"),
    commentHint,
    contextHint,
    promptScrollHint,
    keybindingHint(
      theme,
      keybindings,
      "tui.editor.deleteCharBackward",
      "erase",
    ),
    literalHint(theme, "↑↓", "navigate"),
    keybindingHint(theme, keybindings, "tui.select.confirm", "select"),
    literalHint(theme, "esc", "clear/cancel"),
    alternateCancel.length > 0
      ? literalHint(theme, formatKeyList(alternateCancel), "cancel")
      : null,
  ];
}

export function updateHelpText(
  ctx: HelpTextContext,
  setText: (text: string) => void,
): void {
  const { theme, keybindings } = ctx;
  const commentToggle = ctx.commentToggle;
  const promptScrollHint = ctx.contextExpanded
    ? literalHint(theme, "PgUp/PgDn", "prompt")
    : null;
  const commentHint =
    ctx.allowComment && !commentToggle.disabled
      ? literalHint(theme, commentToggle.spec, "toggle context")
      : null;
  const contextHint = ctx.contextIsCollapsible
    ? literalHint(
        theme,
        ctx.contextToggleKey,
        ctx.contextExpanded ? "collapse context" : "expand context",
      )
    : null;

  if (ctx.mode === "freeform" || ctx.mode === "comment") {
    setText(
      buildHelpText(
        editorModeHints(theme, keybindings, ctx.mode === "comment"),
        theme,
      ),
    );
    return;
  }

  const hints = ctx.allowMultiple
    ? multiSelectHints(theme, keybindings, commentHint, contextHint, promptScrollHint)
    : singleSelectHints(theme, keybindings, commentHint, contextHint, promptScrollHint);
  setText(buildHelpText(hints, theme));
}
