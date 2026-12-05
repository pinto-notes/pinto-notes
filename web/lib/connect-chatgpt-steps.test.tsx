// @vitest-environment happy-dom
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it, vi } from "vitest";
import Post from "../app/blog/connect-chatgpt-to-your-notes/page";
import { CHATGPT_PLUGIN_URL } from "./facts";
import { post } from "./posts";

vi.mock("next/navigation", () => ({ usePathname: () => "/blog/connect-chatgpt-to-your-notes", useRouter: () => ({ push: () => {} }) }));

// Experiment B60 (5 Dec 2026, blog-growth/EXPERIMENTS.md, research/connect-chatgpt-deep-pass-2026-12-05.md). In 28 days,
// 4 of about 17 human entrants came from a ChatGPT answer (utm_source=chatgpt.com) and 2 of them pressed the answer card's
// Download for iPhone; nobody else pressed it. The answer ended "choose Allow on your Mac", the table said "Needs Pinto
// Notes on a Mac", and the picture under the answer showed the old app steps. Connecting is in the browser since 29 Oct,
// so the answer now gives the three real steps, with the plugin link in step 1, then the same card, and the plugin page
// picture replaces the old steps picture. Title, H1, URL and description stay (an answer engine page).

const src = readFileSync(join(process.cwd(), "app", "blog", "connect-chatgpt-to-your-notes", "page.tsx"), "utf8");
const answer = /answer=\{[\s\S]*?<\/Answer>/.exec(src)?.[0] ?? "";
const html = renderToStaticMarkup(<Post />);
const doc = new DOMParser().parseFromString(`<!doctype html><body>${html}</body>`, "text/html");

describe("the ChatGPT post's short answer (B60)", () => {
  it("gives the three steps to connect, then the same download card", () => {
    expect(answer).toContain("Connect ChatGPT in three steps");
    const steps = /<ol>([\s\S]*?)<\/ol>/.exec(answer)?.[1] ?? "";
    expect(steps.match(/<li>/g)).toHaveLength(3);
    expect(steps).toMatch(/<li>Open <a href=\{CHATGPT_PLUGIN_URL\} rel="noopener">the Pinto Notes plugin in ChatGPT<\/a> and press its connect button\.<\/li>/);
    expect(steps).toContain("A page on pintonotes.com opens. Sign in there, or sign up, with an email code, Google or Apple.");
    expect(steps).toContain("Choose Allow. ChatGPT can now search, read, write and edit your notes, except locked notes.");
    expect(answer.indexOf("<ol>")).toBeLessThan(answer.indexOf("<PostCta"));
    // The card is the one B1 put there, unchanged, so card clicks read against the same card.
    expect(answer).toContain('<PostCta slug="connect-chatgpt-to-your-notes" position="answer" title="Notes ChatGPT can search, write and edit.">');
    expect(src.match(/<PostCta /g)).toHaveLength(1);
  });

  it("renders the steps on the first screen, with the plugin link, before the rest of the post", () => {
    const top = doc.querySelector("[data-short], article > div:nth-of-type(2)")!;
    const items = [...top.querySelectorAll("ol > li")].map((li) => li.textContent);
    expect(items).toHaveLength(3);
    expect(top.querySelector(`ol a[href="${CHATGPT_PLUGIN_URL}"]`)).not.toBeNull();
    expect(CHATGPT_PLUGIN_URL).toMatch(/^https:\/\/chatgpt\.com\/plugins\//);
    expect(top.textContent).toContain("It depends on where your notes live");
  });

  it("shows the plugin page under the answer, not the old app steps or the app's Allow sheet", () => {
    expect(src).toMatch(/hero=\{<PostFigure priority src="\/blog\/news\/chatgpt-pinto-notes-plugin"/);
    expect(src.match(/chatgpt-pinto-notes-plugin/g)).toHaveLength(1);
    expect(html).not.toContain("amber-notes-connect-chatgpt-steps");
    expect(html).not.toContain("amber-notes-allow-chatgpt-access");
  });

  it("says nothing about a Mac, a number or a read-only choice to connect, and gives the device only as the fallback", () => {
    const text = doc.body.textContent ?? "";
    expect(text).not.toMatch(/Allow on your Mac|Needs Pinto Notes on a Mac|needs Pinto Notes on your Mac|shows a number|type it in Pinto Notes|No Mac nearby|Read and edit\.|Read only/);
    expect(text).toContain("If the browser can't unlock your notes, the page asks you to approve on your iPhone or Mac instead.");
    expect(text).toContain("Yes: one Allow lets it read and edit your notes, except locked notes.");
    expect(text).toContain("Nothing is shared until you sign in on pintonotes.com and choose Allow.");
  });

  it("keeps the title, H1, URL and description", () => {
    const x = post("connect-chatgpt-to-your-notes");
    expect(x.title).toBe("How to connect ChatGPT to your notes");
    expect(x.description).toBe("What ChatGPT can do with Apple Notes, Notion and Google Drive today, where each stops, and how to let it write to your notes from any chat.");
    expect(src).toContain('export const metadata = postMetadata("connect-chatgpt-to-your-notes");');
    expect(doc.querySelector("h1")?.textContent).toBe("How to connect ChatGPT to your notes");
  });

  it("keeps the copy plain: no dashes, no first person, no iPad, no Incredible", () => {
    const text = answer.replace(/<[^>]+>/g, " ").replace(/\{\/\*[\s\S]*?\*\/\}/g, "");
    expect(text).not.toMatch(/[–—]|\bI\b|iPad|Incredible/);
  });
});
