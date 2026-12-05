import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";
import { APPLE_ON_WEB, GOOGLE_ON_WEB } from "./connect";
import { SIGN_IN_LEDE, newAccountWords } from "@/app/connect/BrowserScreens";
import { CHATGPT_PLUGIN_URL, CLAUDE_DIRECTORY_URL, MCP_URL } from "./facts";

// Experiment B59 (4 Dec 2026, blog-growth/EXPERIMENTS.md, research/mcp-server-deep-pass-2026-12-04.md). Most readers of
// /blog/mcp-server arrive "direct" on a desktop from an MCP directory listing whose website link is this page. The page
// opened on a launch picture and the address, and said connecting needs the app and a number typed on a Mac. Connecting
// happens in the browser (sign in or sign up, Allow) since 17 Nov 2026, so the short answer now gives the three steps and
// then the download card: the app is where you read what your AI wrote.

const root = join(process.cwd(), "..");
const read = (...p: string[]) => readFileSync(join(root, ...p), "utf8");
const page = read("web", "app", "blog", "mcp-server", "page.tsx");
const answer = /answer=\{[\s\S]*?<\/Answer>/.exec(page)?.[0] ?? "";

describe("the MCP server post's short answer (B59)", () => {
  it("gives the three steps to connect, then the download card, before the launch picture and the address", () => {
    expect(answer).toContain("Connect it in three steps");
    const steps = /<ol>([\s\S]*?)<\/ol>/.exec(answer)?.[1] ?? "";
    expect(steps.match(/<li>/g)).toHaveLength(3);
    expect(steps).toContain("{MCP_URL}");
    expect(steps).toMatch(/pintonotes\.com\/connect\. Sign in there, or sign up with an email code, Google or Apple\./);
    expect(steps).toMatch(/Choose Allow\./);
    expect(answer).toMatch(/<PostCta slug="mcp-server" position="answer" title="[^"]*\bAI\b[^"]*[.?]"/);
    expect(answer.indexOf("<ol>")).toBeLessThan(answer.indexOf("<PostCta"));
    expect(page.indexOf("answer={")).toBeLessThan(page.indexOf("hero={"));
    expect(page.indexOf("<PostCta")).toBeLessThan(page.indexOf("<h2>The address</h2>"));
    expect(page.match(/<PostCta /g)).toHaveLength(1);
  });

  it("links the two listings and jumps to the sections the steps lean on", () => {
    expect(answer).toContain("href={CLAUDE_DIRECTORY_URL}");
    expect(answer).toContain("href={CHATGPT_PLUGIN_URL}");
    expect(CLAUDE_DIRECTORY_URL).toMatch(/^https:\/\/claude\.ai\/directory\//);
    expect(CHATGPT_PLUGIN_URL).toMatch(/^https:\/\/chatgpt\.com\/plugins\//);
    for (const id of ["install", "access", "tools"]) {
      expect(answer).toContain(`href: "#${id}"`);
      expect(page).toContain(`id="${id}"`);
    }
  });

  it("no longer says connecting needs the app, a password or a number typed on a Mac", () => {
    expect(page).not.toMatch(/You need the free app/);
    expect(page).not.toMatch(/approve on your Mac by typing the number/);
    expect(page).not.toMatch(/email and password/);
    expect(page).not.toMatch(/Pinto Notes on their Mac asks/);
    expect(page).toMatch(/signs up, with an email\s+code, Google or Apple/);
    expect(page).toMatch(/If the browser can&apos;t unlock their notes, they approve in Pinto Notes on iPhone or Mac/);
  });

  it("says only what the connect page and the server do", () => {
    // Sign in or sign up on the page with an email code, Google or Apple, then Allow (lib/connect-browser.ts).
    expect(APPLE_ON_WEB).toBe(true);
    expect(GOOGLE_ON_WEB).toBe(true);
    expect(SIGN_IN_LEDE).toBe("Sign in or sign up, then choose Allow.");
    const browser = read("web", "lib", "connect-browser.ts");
    expect(browser).toMatch(/Sign in or sign up: an email code[\s\S]*Google or[\s/]+Apple[\s\S]*No password/);
    expect(browser).toContain("No app and no number.");
    // A new account made on the page reads its notes in the app on iPhone or Mac.
    expect(newAccountWords("mac", "Claude").line).toContain("Pinto Notes is an app for iPhone and Mac");
    // The server answers on the page; Advanced protection ("strict") goes to the app, or the recovery key.
    const oauth = read("supabase", "functions", "mcp", "oauth.ts");
    expect(oauth).toMatch(/strict: \[409, "Your notes' key is only on your devices\. Allow it in Pinto Notes on your iPhone or Mac\."\]/);
    expect(read("web", "app", "connect", "page.tsx")).toMatch(/approve on your iPhone or Mac, or here with your recovery key/);
    // What Allow lets it do (the consent's scope), as the steps say: search, read, write and edit.
    expect(browser).toContain('SCOPE = "It can read, create and edit your notes, except locked notes, until you disconnect it."');
    expect(MCP_URL).toBe("https://mcp.pintonotes.com");
  });

  it("is the website the directory listings send people to", () => {
    expect(JSON.parse(read("server.json")).websiteUrl).toBe("https://pintonotes.com/blog/mcp-server");
    expect(JSON.parse(read("plugins", "amber-notes", ".claude-plugin", "plugin.json")).homepage).toBe("https://pintonotes.com/blog/mcp-server");
    expect(read("supabase", "functions", "mcp", "card.ts")).toContain('homepage: "https://pintonotes.com/blog/mcp-server"');
  });

  it("keeps the copy plain: no dashes, no first person, no iPad, and names ChatGPT and Claude only in the listings line", () => {
    const text = answer.replace(/<[^>]+>/g, " ");
    expect(text).not.toMatch(/[–—]|\bI\b|iPad|Incredible/);
    const lines = answer.split(/<\/(?:p|li)>/);
    for (const l of lines) if (/ChatGPT|Claude/.test(l.replace(/\{[A-Z_]+\}/g, ""))) expect(l).toContain("Also listed:");
  });
});
