#!/usr/bin/env bun

import { spawn } from "node:child_process";
import { readFileSync, statSync } from "node:fs";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const SCRIPT_DIR = dirname(fileURLToPath(import.meta.url));
const IDE_SNAPS = join(
  SCRIPT_DIR,
  "..",
  "agent",
  "extensions",
  "ide",
  "components",
);
const EXT_SNAPS = join(SCRIPT_DIR, "..", "agent", "extensions");
const FONT_FAMILY = process.env.FONT_FAMILY || "JetBrainsMono Nerd Font";
const FREEZE_ARGS: string[] = [
  "--language",
  "plain",
  "--background",
  "#101033",
];
FREEZE_ARGS.push("--font.family", FONT_FAMILY);
FREEZE_ARGS.push(
  "--font.size",
  "14",
  "--padding",
  "10,20,10,20",
  "--border.radius",
  "8",
);

const FEATURES: Record<string, { snap: string; test: string }> = {
  bookmarks: {
    snap: join(IDE_SNAPS, "bookmarks", "__snapshots__", "index.test.ts.snap"),
    test: "renders all bookmarks with consistent padding",
  },
  changes: {
    snap: join(IDE_SNAPS, "changes", "__snapshots__", "renderer.test.ts.snap"),
    test: "then renders left focus indicator when focused on changes",
  },
  symbols: {
    snap: join(IDE_SNAPS, "symbols", "__snapshots__", "index.test.ts.snap"),
    test: "after cycle - all filter",
  },
  "move-mode": {
    snap: join(IDE_SNAPS, "changes", "__snapshots__", "move-mode.test.ts.snap"),
    test: "then renders full split-panel with move indicator",
  },
  oplog: {
    snap: join(IDE_SNAPS, "oplog", "__snapshots__", "index.test.ts.snap"),
    test: "renders all operations with consistent padding",
  },
  "pull-requests": {
    snap: join(
      IDE_SNAPS,
      "pull-requests",
      "__snapshots__",
      "index.test.ts.snap",
    ),
    test: "renders all PRs with consistent padding",
  },
  "symbol-references": {
    snap: join(
      IDE_SNAPS,
      "symbol-references",
      "__snapshots__",
      "index.test.ts.snap",
    ),
    test: "renders caller symbols with file paths and line numbers",
  },
  "reverse-history-search": {
    snap: join(
      EXT_SNAPS,
      "reverse-history-search",
      "__snapshots__",
      "snapshot.test.ts.snap",
    ),
    test: "renders history search results with query filter",
  },
  "bookmark-prompt": {
    snap: join(
      IDE_SNAPS,
      "bookmark-prompt",
      "__snapshots__",
      "index.test.ts.snap",
    ),
    test: "renders multiple bookmarks with consistent padding",
  },
};

function parseSnapFile(path: string): Record<string, string> {
  const content = readFileSync(path, "utf8");
  // Snap files are valid JS modules: exports[`name 1`] = `"string"`;
  // Values are template literals wrapping a quoted string, so we strip the outer quotes and whitespace.
  const raw: Record<string, unknown> = {};
  new Function("exports", content)(raw);
  const exports: Record<string, string> = {};
  for (const [key, value] of Object.entries(raw)) {
    if (typeof value === "string") {
      exports[key] = value.trim().replace(/^"|"$/g, "");
    }
  }
  return exports;
}

const FREEZE_CMD = process.env.FREEZE_BIN || "freeze";

function renderToPNG(text: string, output: string): Promise<void> {
  return new Promise((resolve, reject) => {
    const child = spawn(FREEZE_CMD, [...FREEZE_ARGS, "-o", output]);
    child.stdin.write(text);
    child.stdin.end();
    child.on("close", (code) =>
      code === 0 ? resolve() : reject(new Error(`exit ${code}`)),
    );
    child.on("error", reject);
  });
}

async function renderFeature(
  feature: string,
  snapPath: string,
  testName: string,
): Promise<void> {
  process.stdout.write(`${feature}: `);

  const exports = parseSnapFile(snapPath);
  const matchedKey = Object.keys(exports).find((name) =>
    name.includes(testName),
  );

  if (!matchedKey) {
    console.log(`SKIP (no export matching "${testName}")`);
    return;
  }

  const output = join(SCRIPT_DIR, `${feature}.png`);
  await renderToPNG(exports[matchedKey], output);
  const size = statSync(output).size;
  console.log(`OK ${(size / 1024).toFixed(1)} KB`);
}

async function main() {
  for (const [feature, { snap, test }] of Object.entries(FEATURES)) {
    try {
      await renderFeature(feature, snap, test);
    } catch (err) {
      console.error(`FAIL: ${err}`);
    }
  }
}

main();
