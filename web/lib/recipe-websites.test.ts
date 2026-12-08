import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

// Experiment B64 (8 Dec 2026, blog-growth research/recipe-deep-pass-2026-12-08.md): on the recipe template post, 5 human
// entrants in 28 days (3 on an iPhone), 0 copies and 0 card clicks; the two who read furthest scrolled past the template to the
// questions. The searches return recipe apps (Paprika, Mela, Crouton) that lead with saving a recipe from a website and scaling
// it. The card sold only "a clean copy". The recipe box does both through your AI, so the card and the last answer say that.
const WEB = process.cwd();
const SLUG = "apple-notes-recipe-template";
const src = readFileSync(join(WEB, "app", "blog", SLUG, "page.tsx"), "utf8");
const page = src.replace(/^\s*\/\/.*$/gm, "");
const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(page)?.[0] ?? "";
const cards = [...page.matchAll(/<PostCta slug="apple-notes-recipe-template" position="([\w-]+)"[^>]*title="([^"]+)"[^>]*>([\s\S]*?)<\/PostCta>/g)];
const text = (s: string) => s.replace(/<[^>]+>/g, " ").replace(/&apos;/g, "'").replace(/\s+/g, " ").trim();
const lastAnswer = /Is there a recipe app that works like Apple Notes\?", a: \[\s*"([^"]+)"/.exec(page)?.[1] ?? "";
const box = JSON.parse(readFileSync(join(WEB, "content", "templates", "recipe-box.json"), "utf8"));

describe("the recipe post sells saving recipes from websites (B64)", () => {
  it("says it on the one answer card (a phone shows it above the template)", () => {
    expect(cards.map((c) => c[1])).toEqual(["answer"]);
    const [whole, , title, body] = cards[0];
    expect(answer).toContain(whole);
    expect(title).toBe("Saving recipes from websites?");
    expect(text(body)).toBe("Paste one into your AI and Pinto Notes' free recipe box keeps just the recipe, without the life story: servings, ingredients to tick off and short steps. Ask it to halve one for two.");
    expect(page).not.toContain("Want recipes that tidy themselves?");
  });

  it("says the same in the last answer, with your AI, not a named one", () => {
    expect(lastAnswer).toBe("Pinto Notes is a free notes app with a recipe box template. Paste a recipe from any website into your AI and it saves just the recipe, with the ingredients as a checklist, then files it in your box. Your AI can halve a recipe for two, or find one that uses what you have.");
    expect(page).not.toContain("Paste a recipe into ChatGPT or Claude");
  });

  it("claims only what the recipe box template does", () => {
    const prompt: string = box.prompt.default;
    expect(prompt).toContain("When I paste a recipe, clean it up");
    expect(prompt).toContain("a title, servings and time on one line, the ingredients as a checklist");
    expect(prompt).toContain("short numbered steps, without the life story");
    expect(prompt).toContain("Save it as a sub-note with create");
    expect(prompt).toContain("When I ask what to cook, look through the box with search");
    expect(box.asks).toContain("Halve the lentil soup for two.");
    expect(box.asks).toContain("What can I make with chickpeas and spinach?");
  });

  it("leaves the title, the template and the side-by-side alone", () => {
    expect(src).toContain('postMetadata("apple-notes-recipe-template", { title: "Apple Notes recipe template, with a recipe box" })');
    expect(src).toContain("const TEMPLATE = `# Lentil soup with lemon");
    expect(src).toContain('<Keep title="Recipe for Apple Notes" text={TEMPLATE} fold={10}');
    expect(src).toContain('line: "Paste a recipe into your AI and it saves a clean copy like this, then files it in your recipe box."');
  });

  it("keeps the new copy plain", () => {
    const copy = [cards[0][2], text(cards[0][3]), lastAnswer].join(" ");
    expect(copy).not.toMatch(/[–—]|\bI\b|\bmy\b|\bme\b|iPad|Incredible|ChatGPT|Claude/);
  });
});
