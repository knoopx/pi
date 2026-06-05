import { readFile, readdir } from "node:fs/promises";
import { join } from "node:path";
import { getAgentDir } from "@earendil-works/pi-coding-agent";
import {
  bundledThemes,
  type ThemeRegistration,
} from "shiki";
import { PI_THEME_NAME, type ShikiTheme } from "./constants";

/**
 * Builds the complete shiki ThemeRegistration for the active pi theme.
 * Structured exactly like the real @shikijs/themes registrations
 * (e.g. github-dark: full `colors` UI map + full `tokenColors` scope
 * rules). Every color value comes from the pi theme's own palette
 * (colors/vars in agent/themes/*.json) — no remapping of any other
 * theme's hex values, no fallbacks.
 */

interface PiThemeJson {
  name?: string;
  vars?: Record<string, string>;
  colors?: Record<string, string>;
}

function resolveColor(
  colors: Record<string, string>,
  vars: Record<string, string>,
  name: string,
): string {
  const value = colors[name] ?? "";
  return vars[value] ?? value;
}

function buildTheme(
  vars: Record<string, string>,
  colors: Record<string, string>,
): ThemeRegistration {
  const c = (name: string): string => resolveColor(colors, vars, name);
  const rule = (scope: string | string[], foreground: string) => ({
    scope,
    settings: { foreground },
  });
  const styledRule = (
    scope: string | string[],
    foreground: string,
    fontStyle: string,
  ) => ({ scope, settings: { foreground, fontStyle } });

  return {
    name: PI_THEME_NAME,
    displayName: "pi",
    type: "dark",
    semanticHighlighting: true,
    colors: {
      "activityBar.activeBorder": c("accent"),
      "activityBar.background": vars.base01,
      "activityBar.border": vars.base02,
      "activityBar.foreground": c("text"),
      "activityBar.inactiveForeground": c("muted"),
      "activityBarBadge.background": vars.base02,
      "activityBarBadge.foreground": c("text"),
      "badge.background": vars.base02,
      "badge.foreground": c("text"),
      "breadcrumb.activeSelectionForeground": c("text"),
      "breadcrumb.focusForeground": c("text"),
      "breadcrumb.foreground": c("muted"),
      "breadcrumbPicker.background": vars.base01,
      "button.background": vars.base02,
      "button.foreground": c("text"),
      "button.hoverBackground": vars.base03,
      "button.secondaryBackground": vars.base02,
      "button.secondaryForeground": c("text"),
      "button.secondaryHoverBackground": vars.base03,
      "checkbox.background": vars.base02,
      "checkbox.border": vars.base02,
      "debugToolBar.background": vars.base01,
      descriptionForeground: c("muted"),
      "diffEditor.insertedTextBackground": `${c("toolDiffAdded")}30`,
      "diffEditor.removedTextBackground": `${c("toolDiffRemoved")}30`,
      "dropdown.background": vars.base01,
      "dropdown.border": vars.base02,
      "dropdown.foreground": c("text"),
      "dropdown.listBackground": vars.base01,
      "editor.background": vars.base00,
      "editor.findMatchBackground": `${c("accent")}44`,
      "editor.findMatchHighlightBackground": `${c("accent")}22`,
      "editor.focusedStackFrameHighlightBackground": `${vars.base0B}33`,
      "editor.foldBackground": `${vars.base03}15`,
      "editor.foreground": c("text"),
      "editor.inactiveSelectionBackground": `${vars.base0C}22`,
      "editor.lineHighlightBackground": vars.base01,
      "editor.linkedEditingBackground": `${vars.base0C}22`,
      "editor.selectionBackground": `${vars.base0C}44`,
      "editor.selectionHighlightBackground": `${vars.base0C}33`,
      "editor.selectionHighlightBorder": vars.base0C,
      "editor.stackFrameHighlightBackground": `${vars.base09}25`,
      "editor.wordHighlightBackground": `${vars.base0C}00`,
      "editor.wordHighlightBorder": `${vars.base0C}00`,
      "editor.wordHighlightStrongBackground": `${vars.base0C}00`,
      "editor.wordHighlightStrongBorder": `${vars.base0C}99`,
      "editorBracketHighlight.foreground1": c("accent"),
      "editorBracketHighlight.foreground2": c("syntaxNumber"),
      "editorBracketHighlight.foreground3": vars.base0F,
      "editorBracketHighlight.foreground4": c("accent"),
      "editorBracketHighlight.foreground5": c("syntaxNumber"),
      "editorBracketHighlight.foreground6": vars.base0F,
      "editorBracketMatch.background": `${vars.base0C}50`,
      "editorBracketMatch.border": `${vars.base0C}00`,
      "editorCursor.foreground": c("accent"),
      "editorError.foreground": c("error"),
      "editorGroup.border": vars.base02,
      "editorGroupHeader.tabsBackground": vars.base01,
      "editorGroupHeader.tabsBorder": vars.base02,
      "editorGutter.addedBackground": c("toolDiffAdded"),
      "editorGutter.deletedBackground": c("toolDiffRemoved"),
      "editorGutter.modifiedBackground": c("accent"),
      "editorIndentGuide.activeBackground": vars.base04,
      "editorIndentGuide.background": vars.base03,
      "editorLineNumber.activeForeground": c("text"),
      "editorLineNumber.foreground": vars.base03,
      "editorOverviewRuler.border": vars.base02,
      "editorWarning.foreground": c("warning"),
      "editorWhitespace.foreground": vars.base03,
      "editorWidget.background": vars.base01,
      errorForeground: c("error"),
      focusBorder: c("accent"),
      foreground: c("text"),
      "gitDecoration.addedResourceForeground": c("success"),
      "gitDecoration.conflictingResourceForeground": c("error"),
      "gitDecoration.deletedResourceForeground": c("error"),
      "gitDecoration.ignoredResourceForeground": c("muted"),
      "gitDecoration.modifiedResourceForeground": c("accent"),
      "gitDecoration.submoduleResourceForeground": c("muted"),
      "gitDecoration.untrackedResourceForeground": c("success"),
      "input.background": vars.base01,
      "input.border": vars.base02,
      "input.foreground": c("text"),
      "input.placeholderForeground": c("muted"),
      "list.activeSelectionBackground": vars.base02,
      "list.activeSelectionForeground": c("text"),
      "list.focusBackground": vars.base02,
      "list.hoverBackground": vars.base01,
      "list.hoverForeground": c("text"),
      "list.inactiveFocusBackground": vars.base01,
      "list.inactiveSelectionBackground": vars.base01,
      "list.inactiveSelectionForeground": c("text"),
      "notificationCenterHeader.background": vars.base01,
      "notificationCenterHeader.foreground": c("muted"),
      "notifications.background": vars.base01,
      "notifications.border": vars.base02,
      "notifications.foreground": c("text"),
      "notificationsErrorIcon.foreground": c("error"),
      "notificationsInfoIcon.foreground": vars.base0C,
      "notificationsWarningIcon.foreground": c("syntaxNumber"),
      "panel.background": vars.base01,
      "panel.border": vars.base02,
      "panelInput.border": vars.base03,
      "panelTitle.activeBorder": c("accent"),
      "panelTitle.activeForeground": c("text"),
      "panelTitle.inactiveForeground": c("muted"),
      "peekViewEditor.background": `${vars.base01}88`,
      "peekViewEditor.matchHighlightBackground": `${c("accent")}33`,
      "peekViewResult.background": vars.base01,
      "peekViewResult.matchHighlightBackground": `${c("accent")}33`,
      "pickerGroup.border": vars.base03,
      "pickerGroup.foreground": c("text"),
      "progressBar.background": c("accent"),
      "quickInput.background": vars.base01,
      "quickInput.foreground": c("text"),
      "scrollbar.shadow": "#0008",
      "scrollbarSlider.activeBackground": `${c("muted")}88`,
      "scrollbarSlider.background": `${c("muted")}33`,
      "scrollbarSlider.hoverBackground": `${c("muted")}44`,
      "settings.headerForeground": c("text"),
      "settings.modifiedItemBackground": c("accent"),
      "sideBar.background": vars.base01,
      "sideBar.border": vars.base02,
      "sideBar.foreground": c("text"),
      "sideBarSectionHeader.background": vars.base01,
      "sideBarSectionHeader.border": vars.base02,
      "sideBarSectionHeader.foreground": c("text"),
      "sideBarTitle.foreground": c("text"),
      "statusBar.background": vars.base01,
      "statusBar.border": vars.base02,
      "statusBar.debuggingBackground": vars.base08,
      "statusBar.debuggingForeground": vars.base05,
      "statusBar.foreground": c("muted"),
      "statusBar.noFolderBackground": vars.base01,
      "statusBar.remoteBackground": vars.base01,
      "statusBarItem.prominentBackground": vars.base02,
      "statusBarItem.remoteForeground": c("text"),
      "tab.activeBackground": vars.base01,
      "tab.activeBorder": vars.base01,
      "tab.activeBorderTop": c("accent"),
      "tab.activeForeground": c("text"),
      "tab.border": vars.base02,
      "tab.hoverBackground": vars.base02,
      "tab.inactiveBackground": vars.base01,
      "tab.inactiveForeground": c("muted"),
      "tab.unfocusedActiveBorder": vars.base01,
      "tab.unfocusedActiveBorderTop": vars.base02,
      "terminal.ansiBlack": vars.base01,
      "terminal.ansiBlue": vars.base0C,
      "terminal.ansiBrightBlack": c("muted"),
      "terminal.ansiBrightBlue": vars.base0C,
      "terminal.ansiBrightCyan": vars.base0C,
      "terminal.ansiBrightGreen": c("success"),
      "terminal.ansiBrightMagenta": vars.base0F,
      "terminal.ansiBrightRed": c("error"),
      "terminal.ansiBrightWhite": vars.base06,
      "terminal.ansiCyan": vars.base0C,
      "terminal.ansiGreen": c("success"),
      "terminal.ansiMagenta": vars.base0F,
      "terminal.ansiRed": c("error"),
      "terminal.ansiWhite": c("text"),
      "terminal.ansiYellow": c("accent"),
      "terminal.background": vars.base00,
      "terminal.foreground": c("text"),
      "terminal.tab.activeBorder": c("accent"),
      "terminalCursor.background": vars.base03,
      "terminalCursor.foreground": c("accent"),
      "textBlockQuote.background": vars.base01,
      "textBlockQuote.border": vars.base03,
      "textCodeBlock.background": vars.base01,
      "textLink.activeForeground": vars.base0C,
      "textLink.foreground": vars.base0C,
      "textPreformat.foreground": c("text"),
      "textSeparator.foreground": vars.base03,
      "titleBar.activeBackground": vars.base01,
      "titleBar.activeForeground": c("text"),
      "titleBar.border": vars.base02,
      "titleBar.inactiveBackground": vars.base01,
      "titleBar.inactiveForeground": c("muted"),
      "tree.indentGuidesStroke": vars.base03,
      "welcomePage.buttonBackground": vars.base02,
      "welcomePage.buttonHoverBackground": vars.base03,
    },
    tokenColors: [
      rule(
        ["comment", "punctuation.definition.comment", "string.comment"],
        c("syntaxComment"),
      ),
      rule(
        [
          "constant",
          "entity.name.constant",
          "variable.other.constant",
          "variable.other.enummember",
          "variable.language",
        ],
        c("syntaxNumber"),
      ),
      rule(["entity", "entity.name"], c("syntaxType")),
      rule("variable.parameter.function", c("text")),
      rule("entity.name.tag", c("syntaxFunction")),
      rule("keyword", c("syntaxKeyword")),
      rule(["storage", "storage.type"], c("syntaxKeyword")),
      rule(
        [
          "storage.modifier.package",
          "storage.modifier.import",
          "storage.type.java",
        ],
        c("text"),
      ),
      rule(
        [
          "string",
          "punctuation.definition.string",
          "string punctuation.section.embedded source",
        ],
        c("syntaxString"),
      ),
      rule("support", c("syntaxFunction")),
      rule("meta.property-name", c("syntaxFunction")),
      rule("variable", c("syntaxVariable")),
      rule("variable.other", c("text")),
      styledRule("invalid.broken", c("syntaxVariable"), "italic"),
      styledRule("invalid.deprecated", c("syntaxVariable"), "italic"),
      styledRule("invalid.illegal", c("syntaxVariable"), "italic"),
      styledRule("invalid.unimplemented", c("syntaxVariable"), "italic"),
      {
        scope: "carriage-return",
        settings: {
          background: c("syntaxVariable"),
          fontStyle: "italic underline",
          foreground: vars.base00,
        },
      },
      rule("message.error", c("syntaxVariable")),
      rule("string variable", c("syntaxFunction")),
      rule(["source.regexp", "string.regexp"], vars.base0C),
      rule(
        [
          "string.regexp.character-class",
          "string.regexp constant.character.escape",
          "string.regexp source.ruby.embedded",
          "string.regexp string.regexp.arbitrary-repitition",
        ],
        vars.base0C,
      ),
      styledRule(
        "string.regexp constant.character.escape",
        c("syntaxString"),
        "bold",
      ),
      rule("support.constant", c("syntaxFunction")),
      rule("support.variable", c("syntaxFunction")),
      rule("meta.module-reference", c("syntaxFunction")),
      rule("punctuation.definition.list.begin.markdown", c("syntaxNumber")),
      styledRule(
        ["markup.heading", "markup.heading entity.name"],
        c("syntaxFunction"),
        "bold",
      ),
      rule("markup.quote", c("muted")),
      styledRule("markup.italic", c("text"), "italic"),
      styledRule("markup.bold", c("text"), "bold"),
      {
        scope: ["markup.underline"],
        settings: { fontStyle: "underline" },
      },
      {
        scope: ["markup.strikethrough"],
        settings: { fontStyle: "strikethrough" },
      },
      rule("markup.inline.raw", c("syntaxString")),
      {
        scope: [
          "markup.deleted",
          "meta.diff.header.from-file",
          "punctuation.definition.deleted",
        ],
        settings: {
          background: `${c("toolDiffRemoved")}40`,
          foreground: c("syntaxVariable"),
        },
      },
      {
        scope: [
          "markup.inserted",
          "meta.diff.header.to-file",
          "punctuation.definition.inserted",
        ],
        settings: {
          background: `${c("toolDiffAdded")}40`,
          foreground: c("syntaxString"),
        },
      },
      {
        scope: ["markup.changed", "punctuation.definition.changed"],
        settings: {
          background: `${c("syntaxNumber")}40`,
          foreground: c("syntaxNumber"),
        },
      },
      {
        scope: ["markup.ignored", "markup.untracked"],
        settings: {
          background: c("muted"),
          foreground: vars.base00,
        },
      },
      styledRule("meta.diff.range", vars.base0F, "bold"),
      rule("meta.diff.header", vars.base0C),
      styledRule("meta.separator", vars.base0C, "bold"),
      rule("meta.output", vars.base0C),
      rule(
        [
          "brackethighlighter.tag",
          "brackethighlighter.curly",
          "brackethighlighter.round",
          "brackethighlighter.square",
          "brackethighlighter.angle",
          "brackethighlighter.quote",
        ],
        c("text"),
      ),
      rule("brackethighlighter.unmatched", c("syntaxVariable")),
      styledRule(
        ["constant.other.reference.link", "string.other.link"],
        vars.base0C,
        "underline",
      ),
      rule(["operator", "keyword.operator"], c("syntaxOperator")),
      rule("punctuation", c("syntaxPunctuation")),
    ],
  };
}

async function readAgentThemeFiles(): Promise<PiThemeJson[]> {
  const themesDir = join(getAgentDir(), "themes");
  const files = await readdir(themesDir).catch((): string[] => []);
  return Promise.all(
    files
      .filter((file) => file.endsWith(".json"))
      .map(async (file) => {
        try {
          return JSON.parse(
            await readFile(join(themesDir, file), "utf-8"),
          ) as PiThemeJson;
        } catch {
          return {} as PiThemeJson;
        }
      }),
  );
}

async function readActiveThemeName(): Promise<string | undefined> {
  try {
    const settings = JSON.parse(
      await readFile(join(getAgentDir(), "settings.json"), "utf-8"),
    ) as Record<string, unknown>;
    const theme = settings.theme;
    return typeof theme === "string" ? theme : undefined;
  } catch {
    return undefined;
  }
}

let themePromise: Promise<ThemeRegistration> | null = null;
export function getPiShikiTheme(): Promise<ThemeRegistration> {
  themePromise ??= (async (): Promise<ThemeRegistration> => {
    const themes = await readAgentThemeFiles();
    const active = await readActiveThemeName();
    const match = themes.find((t) => t.name === active) ?? themes[0];
    if (!match || !match.vars || !match.colors)
      throw new Error("No pi theme found under the agent themes directory");
    return buildTheme(match.vars, match.colors);
  })();
  return themePromise;
}

export async function resolveShikiTheme(
  theme: ShikiTheme,
): Promise<ThemeRegistration> {
  if (theme === PI_THEME_NAME) return getPiShikiTheme();
  const getter = bundledThemes[theme];
  if (!getter) throw new Error(`Unknown shiki theme: ${theme}`);
  return (await getter()).default;
}
