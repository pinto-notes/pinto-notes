import { APP_STORE_LIVE } from "./site";

/// The plain facts about Pinto Notes, written once so the home and help pages, /llms.txt and the
/// blog posts say the same thing. Each sentence stands on its own, so it can be quoted without context.

/// Where a new AI app connects: the address the site shows and hands out. The site's Vercel project
/// proxies it to the Supabase function (middleware.ts); connections made at the function's own
/// address keep working.
export const MCP_URL = "https://mcp.pintonotes.com";

/// The address from before the rename. It's the same server and it stays: connectors people already
/// added, the app's Connect an AI screen, the Claude Code plugin, the Gemini CLI extension and the
/// first MCP Registry entry all call it.
export const OLD_MCP_URL = "https://mcp.ambernotes.app";

/// One sentence for the pages that give the address, so nobody thinks an older connection broke.
export const OLD_MCP_URL_STAYS = `The older address, ${OLD_MCP_URL}, is the same server and keeps working, so anything you connected before needs no change.`;

/// Pinto Notes' listing in Claude's connector directory (published 2 October 2026). Its Connect to
/// Claude button adds the connector in one step; the custom-connector address is the fallback.
/// claude.ai doesn't hand /directory links to the iPhone app, so on a phone this opens in the browser.
export const CLAUDE_DIRECTORY_URL = "https://claude.ai/directory/amber-notes";

/// Pinto Notes' plugin in ChatGPT (approved 28 October 2026; the same link as the app's
/// ConnectWebGuide.listed). Its Connect button starts the sign-in, as Claude's directory listing does.
export const CHATGPT_PLUGIN_URL = "https://chatgpt.com/plugins/plugin_asdk_app_6ace2593e6008191bdbc937f56ece80f";

/// One sentence that tells Pinto Notes apart from the other apps with a similar name.
/// Until the iPhone app is on the App Store, the Mac is the only place to get it.
const DEVICES = APP_STORE_LIVE ? "iPhone and Mac" : "Mac";
/// Where you approve when the browser can't unlock your notes (and where notes are encrypted).
export const ON_DEVICE = APP_STORE_LIVE ? "on your iPhone or Mac" : "on your Mac";

/// How an AI app connects, in one place for /llms.txt, the home and help pages and the posts.
export const CONNECT_FACT =
  `Connecting an AI app happens in the browser: the AI app opens pintonotes.com/connect, you sign in there with an email code, Google or Apple, and choose Allow once. One Allow lets it read and edit your notes, except locked notes. If the browser can't unlock your notes, you approve ${ON_DEVICE} instead. You can disconnect any AI app at any time.`;

export const WHAT_IT_IS =
  `Pinto Notes is a free, open-source notes app for ${DEVICES} that ChatGPT, Claude, Claude Code and Codex can search, read and edit, with your approval.`;

export const FACTS: string[] = [
  WHAT_IT_IS,
  "It works like Apple Notes: folders, pinned notes, checklists, tables and a note list sorted by date.",
  "On the Mac, it imports your Apple Notes with their folders, and leaves Apple Notes unchanged.",
  "It has a built-in MCP server, so AI apps connect to it directly, without a plugin or a server of your own.",
  `Pinto Notes is listed in Claude's connector directory (${CLAUDE_DIRECTORY_URL}): open the listing and choose Connect to Claude.`,
  // Connecting is in the browser since 29 October 2026 (lib/connect-browser.ts): sign in on /connect and
  // Allow once, which gives read and edit. The device is only the fallback (HERE_WORDS in the MCP function).
  CONNECT_FACT,
  "When an AI changes a note, Pinto Notes shows what changed, with Undo, and keeps the previous version in the note's history.",
  APP_STORE_LIVE
    ? "Notes sync between iPhone and Mac through the cloud, and are stored as markdown."
    : "Notes sync between your Macs through the cloud, and are stored as markdown.",
    `Notes are encrypted ${ON_DEVICE} before they sync. Pinto Notes keeps a locked copy of your key so that signing in opens your notes on a new device. That means Pinto Notes could open your notes if it had to, for example under a court order, and so could someone who gets into your account. Advanced protection is being retired: accounts that already turned it on stay end-to-end encrypted until they turn it off, and Pinto Notes can't open their notes or help them back in. While an AI you approved is working, the server opens the notes it asks for in memory; locked notes stay unreadable to it`,

  APP_STORE_LIVE
    ? "The Mac app (macOS 26 or later) is a free download from pintonotes.com, and the iPhone app is on the App Store."
    : "The Mac app (macOS 26 or later) is a free download from pintonotes.com. The iPhone app is coming soon to the App Store.",
  "The code is on GitHub under the MIT license.",
];
