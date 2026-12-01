import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

// Experiment B52 (1 Dec 2026, blog-growth research/wishlist-deep-pass-2026-12-01.md): on the wishlist post, readers stopped at
// "keep track of what you buy somewhere the person can't see", which never said how. "Keep the gifts a surprise" now says how in
// Apple Notes (a second note for each person, shared with everyone but them) and ends on a second card, position surprise.
// The answer card and the side-by-side stay as they were, so the three read apart by position.
const src = readFileSync(join(process.cwd(), "app", "blog", "apple-notes-wishlist-template", "page.tsx"), "utf8");
const body = src.slice(src.indexOf("export default function Page"));
const cards = [...src.matchAll(/<PostCta slug="apple-notes-wishlist-template" position="([\w-]+)"[\s\S]*?<\/PostCta>/g)];
const surprise = cards.find((c) => c[1] === "surprise")?.[0] ?? "";
const section = body.slice(body.indexOf('<h2 id="surprise">'), body.indexOf("More for Apple Notes"));
const gifts = (f: string) => readFileSync(join(process.cwd(), "content", "templates", "gift-ideas.app", "src", f), "utf8");

describe("the wishlist post's surprise section (B52)", () => {
  it("keeps the answer card word for word, under the template and above the side-by-side", () => {
    const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(src)?.[0] ?? "";
    expect(answer).toContain('<PostCta slug="apple-notes-wishlist-template" position="answer" title="Want to track gifts and spending where the family can\'t see?">');
    expect(answer).toContain("<p>Pinto Notes&apos; free gift ideas keeps each person&apos;s ideas, sizes and budget private to you, and shows what&apos;s bought and what&apos;s left before Christmas.</p>");
    expect(answer.indexOf("<Keep")).toBeLessThan(answer.indexOf("<PostCta"));
    expect(answer.indexOf("<PostCta")).toBeLessThan(answer.indexOf("<SideBySide"));
  });

  it("has two cards, answer then surprise, the second after the givers' note and before the links to more posts", () => {
    expect(cards.map((c) => c[1])).toEqual(["answer", "surprise"]);
    expect(section).toContain('<Keep title="Gifts for Emma, not shared with Emma" text={SURPRISE}');
    expect(section.indexOf("<Keep")).toBeLessThan(section.indexOf('position="surprise"'));
  });

  it("sends the how-to's last step to the section instead of leaving the reader with nowhere to tick", () => {
    expect(body).toContain('<a href="#surprise">Keep the gifts a surprise</a>');
    expect(body).not.toContain("Keep track of what you buy somewhere the person can&apos;t see.");
    const faq = /q: "Can I hide the bought checkmarks[^"]*", a: \[\s*"([^"]+)"/.exec(src)?.[1] ?? "";
    expect(faq).toMatch(/second note for each person, shared with everyone but them/);
  });

  it("gives the givers' note one person's wishes with the same prices as the family wishlist, and a giver's name beside a gift", () => {
    const template = /const TEMPLATE = `([\s\S]*?)`;/.exec(src)?.[1] ?? "";
    const note = /const SURPRISE = `([\s\S]*?)`;/.exec(src)?.[1] ?? "";
    expect(note).toMatch(/^# Gifts for Emma\n/);
    for (const wish of ["Pressed flower kit, $35", "Green hoodie, size 10, $30", "Book 4 of her dragon series, $12"]) {
      expect(template).toContain(`- [ ] ${wish}\n`);
      expect(note).toContain(`- [ ] ${wish}`);
    }
    expect(note).toContain("- [ ] Pressed flower kit, $35, Dad\n");
  });

  it("names Apple's iPhone buttons as Apple's support page does, for iOS 27 and iOS 26", () => {
    // support.apple.com/102462 (23 Sep 2026): iOS 27 Share button, Share a Link, "People you choose can edit"; Collaborate
    // button, Manage Shared Note, Add Participant; the first participant joins automatically. iOS 26: Share, Collaborate.
    expect(section).toContain('{ on: "Share it", steps: ["Share", "Share a Link"] }');
    expect(section).toContain('{ on: "Add someone", steps: ["Collaborate", "Manage Shared Note", "Add Participant"] }');
    expect(section).toContain("People you choose can edit");
    expect(section).toContain("The first person you");
    // "Share, then Collaborate" is the iOS 26 path; it's only ever given as that.
    for (const m of src.matchAll(/Share(?: button)?, then Collaborate/g)) expect(src.slice(m.index! - 20, m.index!)).toMatch(/iOS 26 it(&apos;|')s $/);
  });

  it("claims only what the gift ideas template does", () => {
    expect(surprise).toMatch(/still to buy for/);
    expect(gifts("components/events.tsx")).toContain("Still to buy for:");
    expect(surprise).toMatch(/like a gift you gave before/);
    expect(gifts("screens/person.tsx")).toContain('title="Given before"');
    expect(gifts("components/idea-sheet.tsx")).toContain("Given before: ");
    expect(section).toMatch(/Notes\s+doesn&apos;t add up the gifts you&apos;ve ticked/);
  });

  it("keeps the new copy plain: no dashes, no first person, no iPad, no AI by name", () => {
    const text = section.replace(/\{\/\*[\s\S]*?\*\/\}/g, "");
    expect(text).not.toMatch(/[–—]|\bI\b|\bmy\b|\bme\b|iPad|Incredible|ChatGPT|Claude/);
    expect(surprise).toMatch(/title="[^"]+\?"/);
    // No stock picture: on a phone the scene look's café picture added a screen that says nothing about gifts.
    expect(surprise).toContain('look="plain"');
  });
});
