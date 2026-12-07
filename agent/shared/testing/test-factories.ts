import { vi } from "vitest";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

/** The mock ExtensionAPI surface captured by createMockExtensionAPI. */
export interface MockExtensionAPI {
  on: ReturnType<typeof vi.fn>;
  registerTool: ReturnType<typeof vi.fn>;
  registerCommand: ReturnType<typeof vi.fn>;
  registerShortcut: ReturnType<typeof vi.fn>;
  registerFlag: ReturnType<typeof vi.fn>;
  getFlag: ReturnType<typeof vi.fn>;
  registerMessageRenderer: ReturnType<typeof vi.fn>;
  registerEntryRenderer: ReturnType<typeof vi.fn>;
  registerMarkdownTransformer: ReturnType<typeof vi.fn>;
  registerToolRenderer: ReturnType<typeof vi.fn>;
  sendMessage: ReturnType<typeof vi.fn>;
  sendUserMessage: ReturnType<typeof vi.fn>;
  appendEntry: ReturnType<typeof vi.fn>;
  setSessionName: ReturnType<typeof vi.fn>;
  getSessionName: ReturnType<typeof vi.fn>;
  setLabel: ReturnType<typeof vi.fn>;
  exec: ReturnType<typeof vi.fn>;
  getActiveTools: ReturnType<typeof vi.fn>;
  getAllTools: ReturnType<typeof vi.fn>;
  getSettings: ReturnType<typeof vi.fn>;
  setActiveTools: ReturnType<typeof vi.fn>;
  setModel: ReturnType<typeof vi.fn>;
  getThinkingLevel: ReturnType<typeof vi.fn>;
  setThinkingLevel: ReturnType<typeof vi.fn>;
  registerProvider: ReturnType<typeof vi.fn>;
  unregisterProvider: ReturnType<typeof vi.fn>;
  registerMcpServer: ReturnType<typeof vi.fn>;
  unregisterMcpServer: ReturnType<typeof vi.fn>;
  getMcpServers: ReturnType<typeof vi.fn>;
  registerVirtualModel: ReturnType<typeof vi.fn>;
  unregisterVirtualModel: ReturnType<typeof vi.fn>;
  getCommands: ReturnType<typeof vi.fn>;
  events: unknown;
  [key: string]: unknown;
}

export function createMockPi(
  overrides?: Partial<MockExtensionAPI>,
): ExtensionAPI {
  return {
    ...createMockExtensionAPI(),
    getFlag: vi.fn().mockReturnValue(null),
    exec: vi.fn().mockResolvedValue({
      code: 0,
      stdout: "",
      stderr: "",
    }),
    ...overrides,
  } as unknown as ExtensionAPI;
}

export function createMockExtensionAPI(): MockExtensionAPI {
  return {
    on: vi.fn(),
    registerTool: vi.fn(),
    registerCommand: vi.fn(),
    registerShortcut: vi.fn(),
    registerFlag: vi.fn(),
    getFlag: vi.fn(),
    registerMessageRenderer: vi.fn(),
    registerEntryRenderer: vi.fn(),
    registerMarkdownTransformer: vi.fn(),
    registerToolRenderer: vi.fn(),
    sendMessage: vi.fn(),
    sendUserMessage: vi.fn(),
    appendEntry: vi.fn(),
    setSessionName: vi.fn(),
    getSessionName: vi.fn(),
    setLabel: vi.fn(),
    exec: vi.fn(),
    getActiveTools: vi.fn(),
    getAllTools: vi.fn(),
    getSettings: vi.fn(),
    setActiveTools: vi.fn(),
    setModel: vi.fn(),
    getThinkingLevel: vi.fn(),
    setThinkingLevel: vi.fn(),
    registerProvider: vi.fn(),
    unregisterProvider: vi.fn(),
    registerMcpServer: vi.fn(),
    unregisterMcpServer: vi.fn(),
    getMcpServers: vi.fn(),
    registerVirtualModel: vi.fn(),
    unregisterVirtualModel: vi.fn(),
    getCommands: vi.fn(),
    events: {} as ExtensionAPI["events"],
  };
}
