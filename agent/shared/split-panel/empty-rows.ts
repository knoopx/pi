import type { Component } from "@earendil-works/pi-tui";
import type { Theme } from "@earendil-works/pi-coding-agent";
import { renderEmptyRowWithReset } from "./text";


export function createEmptyDiffRow(message: string, theme: Theme): Component {
  return {
    render(width: number): string[] {
      return [renderEmptyRowWithReset(message, width, theme)];
    },
    invalidate(): void {},
  };
}