import type { Theme } from "@earendil-works/pi-coding-agent";
import type { GraphLayout } from "../graph";
import { ChangeRow, type ChangeRowFlags } from "./change-row";
import { ensureWidth } from "../../../../shared/format/ansi-text";
import { renderListPane } from "../../../../shared/split-panel/list-pane-renderer";

interface ChangeListPaneProps {
  changes: Array<{
    changeId: string;
    immutable: boolean;
    description: string;
    author?: string;
    hasConflicts?: boolean;
  }>;
  selectedIndex: number;
  selectedChangeIds: Set<string>;
  currentChangeId: string | null;
  bookmarksByChange: Map<string, string[]>;
  graphLayout: GraphLayout | null;
  loadingState: { loading: boolean };
  focus: "left" | "right";
  side?: "left" | "right";
  filterName?: string;
  mode?: "normal" | "move";
  moveOriginalIndex?: number;
  height: number;
  theme: Theme;
}

export class ChangeListPane {
  private resolveSide(): string {
    return this.props.side ?? "left";
  }

  constructor(private readonly props: ChangeListPaneProps) {}

  render(width: number): string[] {
    if (this.props.loadingState.loading) {
      return [ensureWidth(this.props.theme.fg("dim", " Loading..."), width)];
    }

    return renderListPane({
      items: this.props.changes,
      selectedIndex: this.props.selectedIndex,
      height: this.props.height,
      width,
      theme: this.props.theme,
      emptyMessage: " No changes",
      createRow: (change, idx) => {
        const isCursor = idx === this.props.selectedIndex;
        const isMarked = this.props.selectedChangeIds.has(change.changeId);
        const isFocused = isCursor && this.props.focus === this.resolveSide();
        const isWorkingCopy = this.props.currentChangeId === change.changeId;
        const isMoving =
          this.props.mode === "move" && idx === this.props.selectedIndex;
        const flags: ChangeRowFlags = {
          isCursor,
          isMarked,
          isFocused,
          isWorkingCopy,
          isMoving,
        };
        const bookmarks =
          this.props.bookmarksByChange.get(change.changeId) ?? [];
        return new ChangeRow({
          change: {
            changeId: change.changeId,
            immutable: change.immutable,
            description: change.description,
            author: change.author,
            hasConflicts: change.hasConflicts,
          },
          idx,
          flags,
          bookmarks,
          theme: this.props.theme,
          layout: this.props.graphLayout,
        });
      },
    });
  }
}
