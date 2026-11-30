import { readFileSync } from "node:fs";
import { join } from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import { describe, expect, it, vi } from "vitest";
import { PostCta } from "./PostCta";

vi.mock("next/navigation", () => ({ usePathname: () => "/blog/export-apple-notes-to-markdown", useRouter: () => ({ push: () => {} }) }));

// Experiment B51 (30 Nov 2026, blog-growth EXPERIMENTS.md): readers of the Markdown export post search for every note at once
// ("export all apple notes to markdown", "bulk export"), and the card under the answer offered "Every note as Markdown, without
// exporting". It now gives that job: Pinto's import, then File, Export All Notes, a zip of Markdown files in their folders.
const SLUG = "export-apple-notes-to-markdown";
const src = readFileSync(join(process.cwd(), "app", "blog", SLUG, "page.tsx"), "utf8");
const answer = /answer=\{[\s\S]*?<\/Answer>/.exec(src)?.[0] ?? "";
const consts = /const EXPORT_ALL_STEPS[\s\S]*?\n\};/.exec(src)?.[0] ?? "";
const strings = (code: string) => [...code.matchAll(/"([^"]{12,})"/g)].map((m) => m[1]);

describe("the every-note-at-once card on the Markdown export post (B51)", () => {
  it("sits in the short answer, under Apple's own steps, as the only card there, read by its own position", () => {
    expect(answer).toContain(`<PostCta slug="${SLUG}" position="export-all" look="note"`);
    expect(answer.indexOf("Share, Export as Markdown on iPhone")).toBeLessThan(answer.indexOf("<PostCta"));
    expect(answer.match(/<PostCta /g)).toHaveLength(1);
    expect(src).not.toContain('position="answer"');
    expect(src).not.toContain(`title="Every note as Markdown, without exporting."`);
  });

  it("names the Mac app's own menus, in the order they're used", () => {
    // Pane/Views/RootView.swift: "Import from Apple Notes…" and "Export All Notes…" in File, the export signed in or not.
    const menu = readFileSync(join(process.cwd(), "..", "Pane", "Views", "RootView.swift"), "utf8");
    expect(menu).toContain('Text("Import from Apple Notes…")');
    expect(menu).toContain('Button("Export All Notes\\u{2026}")');
    expect(menu).toContain("signed in or not");
    expect(consts.indexOf("File, Import Notes, Import from Apple Notes")).toBeLessThan(consts.indexOf("File, Export All Notes"));
    // Without Full Disk Access checklists come in as bullet lists (Pane/Views/AppleNotesImport.swift), so the card says so.
    expect(consts).toContain("Checklists keep their ticks with Full Disk Access");
  });

  it("doesn't say Apple exports one note at a time, which isn't tested, and points to the other tools", () => {
    expect(src).not.toContain("It works one note at a time");
    expect(answer).toContain('href="#all"');
    expect(src).toContain('<h2 id="all">');
    expect(src).toContain("apps.apple.com/us/app/exporter/id1099120373");
  });

  it("is written plainly: no dashes, no first person, no iPad, and no ChatGPT or Claude outside a heading", () => {
    for (const line of strings(consts)) {
      expect(line).not.toMatch(/[–—;]/);
      expect(line).not.toMatch(/\b(I|my|we|our)\b/);
      expect(line).not.toMatch(/iPad|ChatGPT|Claude|like Apple Notes/);
    }
    const body = src.replace(/<a [^>]*>[^<]*<\/a>/g, "");
    expect(body).not.toMatch(/\bin my test\b|works like Apple Notes|looks and works like/);
    expect(src).not.toContain("a chat with ChatGPT");
  });

  it("gives an iPhone where the job runs, the App Store, and the link to send to the Mac", () => {
    const html = renderToStaticMarkup(
      <PostCta slug={SLUG} position="export-all" look="note" title="Every note as Markdown files, in their folders." appStoreLive
        steps={["One.", "Two.", "Three."]} macJob={{ fine: "Mac small print.", ios: "The import runs on a Mac." }}>{null}</PostCta>,
    );
    const ios = /<div class="pi pi-ios">([\s\S]*?)<\/div>/.exec(html)?.[1] ?? "";
    expect(ios).toContain("The import runs on a Mac.");
    expect(ios).toContain('data-cta-action="app_store"');
    expect(ios).toContain('data-cta-action="send_link"');
    expect(html).toMatch(/pi-apple pi-not-ios">Mac small print.<\/p>/);
    expect(html).not.toContain("Importing from Apple Notes only reads it");
    for (const step of ["One.", "Two.", "Three."]) expect(html).toContain(step);
  });

  it("leaves every other card as it was", () => {
    const html = renderToStaticMarkup(<PostCta slug="apple-notes-tables" position="answer" title="Try it" appStoreLive><p>Why.</p></PostCta>);
    const ios = /<div class="pi pi-ios">([\s\S]*?)<\/div>/.exec(html)?.[1] ?? "";
    expect(ios).not.toContain("send_link");
    expect(html).toContain("Importing from Apple Notes only reads it");
  });
});
