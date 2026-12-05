import { readdirSync, readFileSync, statSync } from "node:fs";
import { join, relative } from "node:path";
import { describe, expect, it } from "vitest";
import { APPLE_ON_WEB, GOOGLE_ON_WEB } from "./connect";
import { IN_APP, SCOPE } from "./connect-browser";
import { CONNECT_FACT, FACTS, ON_DEVICE } from "./facts";
import { AI_ACCESS, FACTS as PRIVACY_FACTS } from "./privacy";
import { APP_STORE_LIVE } from "./site";
import { FAQ } from "../app/help/questions";

// How connecting an AI works (confirmed 4 Dec 2026 by the release owner). Since 29 Oct 2026 it happens in the browser:
// the AI app opens pintonotes.com/connect, you sign in (email code, Google or Apple) and choose Allow once, and the AI
// can read and edit your notes, except locked notes. Only when the browser can't unlock your notes do you approve on
// your iPhone or Mac. There is no number to type, no read-only choice, and Advanced protection is not a way to connect.
// Every page says so; the /connect flow's own screens, its tests and the release history are left alone.

const web = process.cwd();
const root = join(web, "..");
const read = (...p: string[]) => readFileSync(join(root, ...p), "utf8");

function files(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    if (statSync(path).isDirectory()) return files(path);
    return /\.(ts|tsx)$/.test(name) ? [path] : [];
  });
}

// The /connect flow (its UI and code) describes the device fallback on purpose. The changelog is history.
const SKIP = [/^app\/connect\//, /^lib\/connect[^/]*\.ts$/, /^lib\/changelog-web\.ts$/, /\.test\.tsx?$/];
const pages = [...files(join(web, "app")), ...files(join(web, "lib"))]
  .map((path) => relative(web, path))
  .filter((path) => !SKIP.some((skip) => skip.test(path)));

const OLD: [string, RegExp][] = [
  ["a number to type", /type the number|typing (?:a|the) number|two-digit number|number the page shows|If the page shows a number/i],
  ["approving on a device", /approve (?:it |the connection |each AI app )?(?:in Pinto Notes )?on your (?:iPhone or )?Mac\b(?! instead)/i],
  ["Allow in the app on a Mac", /Allow (?:in Pinto Notes )?on your Mac|Pinto Notes on your Mac asks|asks on your Mac whether|allow it in Pinto Notes on your Mac/i],
  ["Allow in the app", /then Allow in Pinto Notes|Allow when Pinto Notes asks|approve it in Pinto Notes,|You approve each AI app\b/],
  ["the app to connect", /[Nn]eeds Pinto Notes on (?:a|your) Mac|You need the free app|Install Pinto Notes and sign in first|No Mac nearby/],
  ["a password to connect", /signs in there \(email and password/],
  ["the recovery key as the second way", /with your recovery key on pintonotes\.com\)|or on pintonotes\.com with your recovery key/],
  ["Advanced protection as a way to connect", /If you use Advanced protection, you approve|Advanced protection keeps its key on its devices only, so it approves/],
  ["a read-only choice", /chose Read and edit|choose Read only|Read only option/i],
  ["Developer mode for Pinto Notes in ChatGPT", /add it as your own app in Developer mode/],
  // The translated posts: approving on the Mac.
  ["approving on a Mac (translations)", /Allow in Pinto Notes auf dem Mac|bestätige die Verbindung in Pinto Notes auf dem Mac|bestätige den Zugriff auf dem Mac|Allow dans Pinto Notes sur Mac|approuvez dans Pinto Notes sur Mac|approuvez la connexion sur Mac|In Pinto Notes sul Mac scegli Allow|lo chiede sul Mac|autorizza il collegamento in Pinto Notes sul Mac|autorizzalo sul Mac|aprove a conexão no Pinto Notes no Mac|pedir no Mac|aprove no Mac|aprueba el acceso en el Mac|lo pida en el Mac|en Pinto Notes desde el Mac/],
];

describe("how connecting an AI works, on every page", () => {
  it("finds the site's pages to check", () => {
    expect(pages).toContain("lib/facts.ts");
    expect(pages).toContain("app/blog/connect-chatgpt-to-your-notes/page.tsx");
    expect(pages).toContain("app/de/blog/gemini-cli-mit-notizen-verbinden/page.tsx");
    expect(pages).not.toContain("app/connect/ConnectFlowV1.tsx");
  });

  it("never says you approve on a device, type a number, or need the app or a password to connect", () => {
    const hits: string[] = [];
    for (const path of pages) {
      const lines = readFileSync(join(web, path), "utf8").split("\n");
      lines.forEach((line, i) => {
        for (const [what, re] of OLD) if (re.test(line)) hits.push(`${path}:${i + 1} (${what}): ${line.trim().slice(0, 140)}`);
      });
    }
    expect(hits).toEqual([]);
  });

  it("states the browser connect once, for /llms.txt, the home and help pages", () => {
    expect(FACTS).toContain(CONNECT_FACT);
    expect(CONNECT_FACT).toContain("pintonotes.com/connect");
    expect(CONNECT_FACT).toContain("with an email code, Google or Apple, and choose Allow once");
    expect(CONNECT_FACT).toContain("One Allow lets it read and edit your notes, except locked notes.");
    expect(CONNECT_FACT).toContain(`If the browser can't unlock your notes, you approve ${ON_DEVICE} instead.`);
    expect(CONNECT_FACT).not.toMatch(/Read only|read-only|number|recovery key|Advanced protection/i);
  });

  it("words the device as ON_DEVICE: on your Mac until the App Store build is live", () => {
    expect(ON_DEVICE).toBe(APP_STORE_LIVE ? "on your iPhone or Mac" : "on your Mac");
    const help = FAQ.find((q) => q.id === "connect")!.a.join(" ");
    expect(help).toContain("Sign in, or sign up, with an email code, Google or Apple, and choose Allow.");
    expect(help).toContain(`you approve ${ON_DEVICE} instead`);
    expect(FAQ.find((q) => q.id === "ai-access")!.a[0]).toContain("choose Allow on pintonotes.com/connect");
    expect(AI_ACCESS[0].text).toContain(`you approve ${ON_DEVICE} instead`);
    expect(PRIVACY_FACTS[1].text).toContain("sign in on pintonotes.com/connect and choose Allow");
  });

  it("matches what the connect page and the server do", () => {
    // Sign in or sign up with an email code, Google or Apple, then one Allow (lib/connect-browser.ts).
    expect(APPLE_ON_WEB).toBe(true);
    expect(GOOGLE_ON_WEB).toBe(true);
    const browser = read("web", "lib", "connect-browser.ts");
    expect(browser).toMatch(/Sign in or sign up: an email code[\s\S]*Google or[\s/]+Apple[\s\S]*No password/);
    expect(browser).toContain("No app and no number.");
    expect(browser).toContain("Connecting is read and edit.");
    expect(SCOPE).toBe("It can read, create and edit your notes, except locked notes, until you disconnect it.");
    // When the server can't open the key on the page, the account allows it in the app on a device.
    expect(IN_APP.title).toBe("Allow this in Pinto Notes");
    const oauth = read("supabase", "functions", "mcp", "oauth.ts");
    expect(oauth).toMatch(/no_copy: \[409, "Allow it in Pinto Notes on your iPhone or Mac\."\]/);
  });
});
