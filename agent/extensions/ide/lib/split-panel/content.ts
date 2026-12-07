import type { Theme } from "@earendil-works/pi-coding-agent";
import { DiffRow } from "../../../../shared/split-panel/diff-row";
import { expandTabs } from "./text-transforms";
import { FileChangeRow } from "./file-change-row";
import { createEmptyFileChangeRow } from "./empty-rows";

export function renderDiffLinesToRows(
  lines: string[],
  width: number,
  theme: Theme,
): string[] {
  const rows: string[] = [];
  const hunkDividerPattern = /^─+ line \d+ ─+$/;
  for (const line of lines) {
    const expanded = expandTabs(line);
    const isDivider = hunkDividerPattern.test(expanded);
    const row = new DiffRow({ line: ` ${expanded}`, isDivider, theme });
    rows.push(row.render(width)[0]);
  }
  return rows;
}

function computeFileScrollStart(
  fileIndex: number,
  visibleCount: number,
): number {
  return fileIndex >= visibleCount ? fileIndex - visibleCount + 1 : 0;
}

export function renderFileChangeRows(options: {
  files: {
    status: string;
    path: string;
    insertions?: number;
    deletions?: number;
    conflicted?: boolean;
  }[];
  width: number;
  height: number;
  fileIndex: number;
  theme: Theme;
  emptyMessage?: string;
}): string[] {
  const {
    files,
    width,
    height,
    fileIndex,
    theme,
    emptyMessage = " No files changed",
  } = options;
  if (files.length === 0) {
    const empty = createEmptyFileChangeRow(emptyMessage, theme);
    return [...empty.render(width)];
  }
  const visibleCount = height;
  const startIdx = computeFileScrollStart(fileIndex, visibleCount);
  const rows: string[] = [];
  for (let i = 0; i < visibleCount && startIdx + i < files.length; i++) {
    const idx = startIdx + i;
    const file = files[idx];
    const isSelected = idx === fileIndex;
    const row = new FileChangeRow({ file, isSelected, theme });
    rows.push(row.render(width)[0]);
  }

  return rows;
}