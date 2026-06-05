import { describe, expect, it, vi } from "vitest";

const NIX_DEFAULTS = {
  name: "nix-defaults",
  vars: {
    base00: "#191033",
    base01: "#211641",
    base02: "#32245d",
    base03: "#4c3e76",
    base04: "#6e6194",
    base05: "#f8f8f8",
    base06: "#f1f0f4",
    base07: "#fad000",
    base08: "#ff628c",
    base09: "#ffb454",
    base0A: "#fad000",
    base0B: "#a5ff90",
    base0C: "#80fcff",
    base0D: "#fad000",
    base0E: "#faefa5",
    base0F: "#fb94ff",
  },
  colors: {
    text: "base05",
    accent: "base0D",
    dim: "base03",
    error: "base08",
    muted: "base04",
    success: "base0B",
    syntaxComment: "base03",
    syntaxFunction: "base0D",
    syntaxKeyword: "base0E",
    syntaxNumber: "base09",
    syntaxOperator: "base0C",
    syntaxPunctuation: "base06",
    syntaxString: "base0B",
    syntaxType: "base0A",
    syntaxVariable: "base08",
    toolDiffAdded: "base0B",
    toolDiffRemoved: "base08",
    toolDiffContext: "base04",
    warning: "base0A",
  },
};

vi.mock("node:fs/promises", async () => {
  const actual = await vi.importActual<typeof import("node:fs/promises")>(
    "node:fs/promises",
  );
  return {
    ...actual,
    readdir: vi.fn(async () => ["custom.json"]),
    readFile: vi.fn(async (path: string): Promise<string> =>
      path.endsWith("custom.json")
        ? JSON.stringify(NIX_DEFAULTS)
        : JSON.stringify({}),
    ),
  };
});

async function loadFreshTheme(): Promise<
  Awaited<ReturnType<typeof import("../lib/shiki/pi-theme").getPiShikiTheme>>
> {
  vi.resetModules();
  const { getPiShikiTheme } = await import("../lib/shiki/pi-theme");
  return getPiShikiTheme();
}

describe("pi shiki theme", () => {
  it("builds the custom shiki theme from the active pi theme json", async () => {
    const theme = await loadFreshTheme();
    expect(theme.name).toBe("pi");
    expect(theme.type).toBe("dark");
    expect(theme.colors?.["editor.background"]).toBe("#191033");
    expect(theme.colors?.["editor.foreground"]).toBe("#f8f8f8");
    expect(theme.colors?.["diffEditor.insertedTextBackground"]).toBe(
      "#a5ff9030",
    );
    expect(theme.colors?.["diffEditor.removedTextBackground"]).toBe(
      "#ff628c30",
    );
    expect(theme.tokenColors?.length).toBeGreaterThanOrEqual(45);
    const fg = (scope: string): string =>
      theme.tokenColors?.find((entry) =>
        Array.isArray(entry.scope)
          ? entry.scope.includes(scope)
          : entry.scope === scope,
      )?.settings?.foreground ?? "";
    expect(fg("comment")).toBe("#4c3e76");
    expect(fg("string")).toBe("#a5ff90");
    expect(fg("keyword")).toBe("#faefa5");
    expect(fg("constant")).toBe("#ffb454");
    expect(fg("operator")).toBe("#80fcff");
    expect(fg("punctuation")).toBe("#f1f0f4");
    expect(fg("entity.name.function")).toBe("");
    expect(fg("support")).toBe("#fad000");
    expect(fg("variable")).toBe("#ff628c");
    expect(fg("entity")).toBe("#fad000");
    // complete theme: UI color map carries the terminal + git + diff colors
    expect(theme.colors?.["terminal.ansiGreen"]).toBe("#a5ff90");
    expect(theme.colors?.["gitDecoration.addedResourceForeground"]).toBe(
      "#a5ff90",
    );
    expect(theme.colors?.["diffEditor.insertedTextBackground"]).toBe(
      "#a5ff9030",
    );
  });

  it("resolves the theme registration with the pi palette", async () => {
    const { getPiShikiTheme } = await import("../lib/shiki/pi-theme");
    const theme = await getPiShikiTheme();
    expect(theme.colors?.["editor.background"]).toBe("#191033");
    expect(theme.colors?.["editor.foreground"]).toBe("#f8f8f8");
  });
});
