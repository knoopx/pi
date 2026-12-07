import type {
  ExtensionAPI,
  ExtensionContext,
} from "@earendil-works/pi-coding-agent";
import { Key, type KeyId } from "@earendil-works/pi-tui";
import { openBookmarksBrowser } from "../components/bookmarks/overlay";
import { openOpLogBrowser } from "../components/oplog/overlay";
import { openPullRequestsBrowser } from "../components/pull-requests/overlay";
import { openChangesBrowser } from "../components/changes/overlay";

interface ShortcutDef {
  key: KeyId;
  description: string;
  handler: (ctx: ExtensionContext) => void;
}

export function registerShortcuts(
  pi: ExtensionAPI,
  promptAndSetBookmark: (
    ctx: ExtensionContext,
    changeId: string,
  ) => Promise<string | null>,
): void {
  const shortcuts: ShortcutDef[] = [
    {
      key: Key.ctrl("b"),
      description: "Open bookmarks browser",
      handler: (ctx) => {
        void openBookmarksBrowser(pi, ctx);
      },
    },
    {
      key: Key.ctrl("k"),
      description: "Open changes browser",
      handler: (ctx) => {
        void openChangesBrowser(pi, ctx, async (cid) =>
          promptAndSetBookmark(ctx, cid),
        );
      },
    },
    {
      key: Key.ctrl("o"),
      description: "Open operation log browser",
      handler: (ctx) => {
        void openOpLogBrowser(pi, ctx);
      },
    },
    {
      key: Key.ctrl("g"),
      description: "Open pull requests browser",
      handler: (ctx) => {
        void openPullRequestsBrowser(pi, ctx);
      },
    },
  ];

  for (const shortcut of shortcuts) {
    pi.registerShortcut(shortcut.key, {
      description: shortcut.description,
      handler(ctx) {
        if (!ctx.hasUI) return;
        shortcut.handler(ctx);
      },
    });
  }
}
