import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

// Experiment B65 (9 Dec 2026, blog-growth research/grocery-deep-pass-2026-12-09.md): on the grocery list template post, 3
// entrants in 7 days and 0 card clicks. The card sold sorting by aisle through your AI, which the page's own answer says
// Reminders' Groceries list does for free. The rivals (AnyList, OurGroceries, Bring!) lead with putting a recipe's ingredients
// on the list in one tap, which neither Notes nor Reminders does. Pinto's meal plan app does it with no AI, so the card and the
// last answer say that. B54's links, question heading and shopping-list wording stay as they were.
const WEB = process.cwd();
const SLUG = "apple-notes-grocery-list-template";
const src = readFileSync(join(WEB, "app", "blog", SLUG, "page.tsx"), "utf8");
const page = src.replace(/^\s*\/\/.*$/gm, "");
const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(page)?.[0] ?? "";
const cards = [...page.matchAll(/<PostCta slug="apple-notes-grocery-list-template" position="([\w-]+)"[^>]*title="([^"]+)"[^>]*>([\s\S]*?)<\/PostCta>/g)];
const text = (s: string) => s.replace(/<[^>]+>/g, " ").replace(/&apos;/g, "'").replace(/\s+/g, " ").trim();
const lastAnswer = /Is there a grocery list that sorts itself\?", a: \[\s*"([^"]+)"/.exec(page)?.[1] ?? "";
const APP = join(WEB, "content", "templates", "meal-plan.app");
const appTests = readFileSync(join(APP, "tests", "app.test.tsx"), "utf8");
const meals = readFileSync(join(APP, "src", "lib", "meals.ts"), "utf8");
const sheet = readFileSync(join(APP, "src", "components", "dinner-sheet.tsx"), "utf8");
const plan = JSON.parse(readFileSync(join(WEB, "content", "templates", "meal-plan.json"), "utf8"));

describe("the grocery list post sells the list made from the week's dinners (B65)", () => {
  it("says it on the one answer card (a phone shows it first)", () => {
    expect(cards.map((c) => c[1])).toEqual(["answer"]);
    const [whole, , title, body] = cards[0];
    expect(answer).toContain(whole);
    expect(title).toBe("Shopping for the week's dinners?");
    expect(text(body)).toBe("Add them to Pinto Notes' free meal plan and it writes the grocery list for you, by aisle, without what's always in the cupboard. Next week, pick a dinner you've had before and its groceries come with it.");
    expect(page).not.toContain("Want a grocery list that sorts itself by aisle?");
  });

  it("says the same first in the last answer, keeping the grocery list template second", () => {
    expect(lastAnswer).toBe("Pinto Notes has a free meal plan that writes the grocery list from the week's dinners, by aisle, and leaves off what's always in the cupboard. Its free grocery list template is sorted by aisle too: tell your AI what you need, even in one long sentence, and it files each item under its aisle.");
  });

  it("claims only what the meal plan app does, without an AI", () => {
    expect(plan.app).toBe(true);
    expect(plan.description).toContain("A week of dinners that writes its own grocery list, by aisle, minus what's in the cupboard. Plan it in the app");
    expect(meals).toContain("export function groceryList(");
    expect(meals).toContain("const home = new Set(cupboard.map(itemKey))");
    expect(sheet).toContain("Had before");
    expect(appTests).toContain(`it("builds one list from the dinners: by aisle, merged, less what's in the cupboard"`);
    expect(appTests).toContain(`it("starts a dinner from one you've had before, recipe and ingredients included"`);
    expect(appTests).toContain(`it("adds a dinner with who cooks and what it needs"`);
  });

  it("leaves the title, the B54 answer and links, the template and the side-by-side alone", () => {
    expect(src).toContain('postMetadata("apple-notes-grocery-list-template", { title: "Apple Notes grocery list template, sorted by aisle" })');
    expect(page).toContain('<h2 id="make-one">How do you make a shopping list in Apple Notes?</h2>');
    expect(page).toContain("Make a new note with a heading for each aisle, in the order you walk the shop");
    expect(src).toContain("const TEMPLATE = `# Grocery list");
    expect(src).toContain('<Keep title="Grocery list for Apple Notes" text={TEMPLATE} fold={10}');
    expect(src).toContain('line: "Tell your AI what you need, in one sentence, and it puts each thing under its aisle."');
    for (const href of ["/blog/apple-notes-checklist-template", "/blog/apple-notes-packing-list-template", "/blog/apple-notes-meal-planner-template",
      "/blog/iphone-notes-meal-plan-template", "/blog/apple-notes-recipe-template", "/blog/apple-notes-templates"]) {
      expect(page).toContain(`href="${href}"`);
    }
  });

  it("keeps the new copy plain", () => {
    const copy = [cards[0][2], text(cards[0][3]), lastAnswer].join(" ");
    expect(copy).not.toMatch(/[–—]|\bI\b|\bmy\b|\bme\b|iPad|Incredible|ChatGPT|Claude/);
  });
});
