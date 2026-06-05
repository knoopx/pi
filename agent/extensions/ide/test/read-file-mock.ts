import { TS_FILES, FILENAME_CONTENTS, EXTENSION_CONTENTS } from "./fixtures";

function lookupInTsFiles(path: string): string | null {
  for (const [key, content] of Object.entries(TS_FILES)) {
    if (path.includes(key)) return content;
  }
  return null;
}

function lookupByExtension(path: string): string | null {
  const ext = path.split(".").pop()?.toLowerCase() ?? "";
  return EXTENSION_CONTENTS[ext] ?? null;
}

/**
 * readFile implementation for the global test setup: serves fixture content
 * for known paths and throws for anything else, so tests never hit the real
 * filesystem.
 */
export async function mockReadFileImplementation(
  path: string | URL,
  _opts: unknown,
): Promise<string> {
  const p = typeof path === "string" ? path : path.toString();
  const byTs = lookupInTsFiles(p);
  if (byTs) return byTs;

  const base = p.split("/").pop() ?? "";
  const byName = FILENAME_CONTENTS[base];
  if (byName) return byName;

  const byExt = lookupByExtension(p);
  if (byExt) return byExt;

  throw new Error(
    `Filesystem mock: no fixture for path "${p}". Tests must not hit the real filesystem.`,
  );
}
