import type { SiteEvent } from "./posthog";

/// The "Find your notes app" chooser in the short answer of /blog/best-notes-app-for-mac (experiment B49, 29 Nov 2026,
/// blog-growth/research/best-notes-app-for-mac-deep-pass-2026-11-29.md). Readers there stayed on the top of the page and the
/// table and left without choosing; Google's own answer for the search ends by asking them how they use notes and on which
/// devices. Three taps answer that, and the pick is the one the article itself gives for that reader, so Pinto Notes is
/// the pick only where the article says it fits: Apple devices only, an AI most weeks, lists or writing.
/// The words are GPT-6.1 Sol's (research folder, codex/out.json), checked against each maker's own pages on 29 Nov 2026.

export type Devices = "apple" | "more";
export type Ai = "weekly" | "rarely";
export type Kind = "lists" | "writing" | "wiki" | "team" | "docs";
export type Answers = { devices?: Devices; ai?: Ai; kind?: Kind };
export type Pick = "pinto" | "apple_notes" | "bear" | "obsidian_wiki" | "obsidian_writing" | "notion" | "craft" | "onenote";

export const QUESTIONS = {
  devices: { label: "Where will you use your notes?", options: [["apple", "Apple devices only"], ["more", "Windows or Android too"]] },
  ai: { label: "Do you use ChatGPT or Claude?", options: [["weekly", "Most weeks"], ["rarely", "Rarely or never"]] },
  kind: {
    label: "What will you put in your notes?",
    options: [["lists", "Lists and quick notes"], ["writing", "Long writing"], ["wiki", "Wiki of linked notes"], ["team", "Team projects"], ["docs", "Documents others will read"]],
  },
} as const;

export const HEADING = "Find your notes app";
export const EMPTY = "Tap your answers to find an app that fits.";
export const ALSO_PINTO = "Pinto Notes is another option if you want your AI to search, read and edit your notes.";

/// Each pick: the app, the section of the post it links to, why it fits and the facts line (price and devices).
export const PICKS: Record<Pick, { app: string; href: string; why: string; facts: string }> = {
  pinto: { app: "Pinto Notes", href: "#pinto-notes", why: "Your AI can search, read and edit your lists, quick notes or longer writing on your Mac and iPhone.", facts: "Free. Mac and iPhone, macOS 26 and iOS 26 or later." },
  apple_notes: { app: "Apple Notes", href: "#apple-notes", why: "Your lists and quick notes stay in sync across your Apple devices through iCloud.", facts: "Free. Mac and iPhone." },
  bear: { app: "Bear", href: "#bear", why: "You write longer notes on Apple devices and can organise your Markdown writing with nested tags.", facts: "Free. Sync $3.99 a month or $39.99 a year. Mac, iPhone. Web with Pro." },
  obsidian_wiki: { app: "Obsidian", href: "#obsidian", why: "You can build your wiki with links between notes and see their connections in a graph.", facts: "Free. Sync from $4 a month, billed yearly. Mac, Windows, Linux, iPhone, Android." },
  obsidian_writing: { app: "Obsidian", href: "#obsidian", why: "You can keep your longer writing in Markdown files and work across your Mac, Windows or Android devices.", facts: "Free. Sync from $4 a month, billed yearly. Mac, Windows, Linux, iPhone, Android." },
  notion: { app: "Notion", href: "#notion", why: "You can keep your team's projects together with shared pages, databases, wikis and boards.", facts: "Free plan. Plus paid. Mac, Windows, web and phones." },
  craft: { app: "Craft", href: "#craft", why: "You can make the notes you share look like finished documents.", facts: "Limited free plan. Plus paid. Mac, iPhone, Windows and web." },
  onenote: { app: "OneNote", href: "#didnt-make-the-list", why: "You can keep lists and quick notes in sync across your Mac and Windows or Android devices.", facts: "Free. Mac, Windows, iPhone, Android and web." },
};

/// The article's own advice ("Which one should you pick?"), as a function of the three answers. Null until they decide it:
/// team projects, documents for others and a wiki decide it alone; lists and writing need the devices, and on Apple devices
/// the AI answer too.
export function pick(a: Answers): Pick | null {
  if (a.kind === "team") return "notion";
  if (a.kind === "docs") return "craft";
  if (a.kind === "wiki") return "obsidian_wiki";
  if (!a.kind || !a.devices) return null;
  if (a.devices === "more") return a.kind === "lists" ? "onenote" : "obsidian_writing";
  if (!a.ai) return null;
  if (a.ai === "weekly") return "pinto";
  return a.kind === "lists" ? "apple_notes" : "bear";
}

/// Pinto Notes as the second option: for a reader on Apple devices only who uses an AI most weeks but whose pick is another
/// app (a wiki, a team, documents for others). Never for a reader who needs Windows or Android, where Pinto Notes doesn't run.
export const alsoPinto = (a: Answers, p: Pick | null): boolean => p !== null && p !== "pinto" && a.devices === "apple" && a.ai === "weekly";

/// Sent each time the chooser shows a different pick (so once per page view per pick). Only the page, the pick and the two
/// answers that decide whether Pinto Notes fits leave the page.
export const pickedEvent = (path: string, slug: string, a: Answers, p: Pick): SiteEvent =>
  ({ event: "blog_chooser_picked", properties: { path, slug, pick: p, devices: a.devices ?? "", ai: a.ai ?? "" }, leaves: false });
