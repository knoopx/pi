import type { ExtensionContext } from "@earendil-works/pi-coding-agent";

export async function openWithXdgOpen(
  ctx: ExtensionContext,
  filePath: string,
  notify?: (msg: string, type?: "info" | "error") => void,
): Promise<void> {
  const { isAbsolute, join } = await import("node:path");
  const { spawn } = await import("node:child_process");
  const fullPath = isAbsolute(filePath) ? filePath : join(ctx.cwd, filePath);
  const child = spawn("xdg-open", [fullPath], {
    cwd: ctx.cwd,
    detached: true,
    stdio: "ignore",
  });
  child.on("error", (err) => {
    notify?.(`Failed to open ${filePath}: ${err.message}`, "error");
  });
  child.unref();
}
