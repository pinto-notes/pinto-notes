import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

// Experiment B57 (3 Dec 2026, blog-growth research/planner-deep-pass-2026-12-03.md): on the planner post, 0 of 7 entrants in
// 28 days copied the template or clicked a card. 3 of the 4 search entrants who stayed went looking for more templates, two of
// them for Pinto's (the site's Templates link, then the one Mac download; the home page's Use template). The post sold Pinto
// only through an AI ("On Sunday it moves what's left to Monday", which the AI does when asked). Now it sells the planner
// feature that needs no AI and that Apple Notes has no button for: today's note, a new note titled with the date and started
// from a planner note you pick, one tap on the calendar button. The answer card says it, a section shows how, and a second
// card ends that section (position "today").
const WEB = process.cwd();
const REPO = join(WEB, "..");
const SLUG = "apple-notes-planner-template";
const src = readFileSync(join(WEB, "app", "blog", SLUG, "page.tsx"), "utf8");
const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(src)?.[0] ?? "";
const cards = [...src.matchAll(/<PostCta slug="apple-notes-planner-template" position="([\w-]+)"[^>]*title="([^"]+)"[^>]*>([\s\S]*?)<\/PostCta>/g)];
const card = (position: string) => cards.find((c) => c[1] === position);
const section = src.slice(src.indexOf('<h2 id="today">'), src.indexOf("More for Apple Notes:"));
const app = (f: string) => readFileSync(join(REPO, "Pane", f), "utf8");
const text = (s: string) => s.replace(/<[^>]+>/g, " ").replace(/&apos;/g, "'").replace(/\s+/g, " ");

describe("the planner post sells today's note (B57)", () => {
  it("says on the answer card what the calendar button does, with no AI", () => {
    const a = card("answer");
    expect(a).toBeDefined();
    expect(answer).toContain(a![0]);
    expect(a![2]).toBe("Want each day's planner page in one tap?");
    const body = text(a![3]);
    expect(body).toContain("the calendar button opens today's note, titled with the date and started from your planner");
    expect(body).not.toMatch(/\bAI\b|ChatGPT|Claude/);
    // The old card's AI pitch is gone from the card.
    expect(src).not.toContain("Want a week that plans itself?");
  });

  it("shows how in its own section, after How to use it and the daily planner, ending on a second card", () => {
    expect(src.indexOf('<h2 id="how">')).toBeLessThan(src.indexOf('<Keep title="Daily planner for Apple Notes"'));
    expect(src.indexOf('<Keep title="Daily planner for Apple Notes"')).toBeLessThan(src.indexOf('<h2 id="today">'));
    expect(section).toContain('<h2 id="today">A new planner page every day, in Pinto Notes</h2>');
    const t = text(section);
    expect(t).toContain("Settings, Today's note");
    expect(t).toContain("calendar button next to New Note");
    expect(t).toContain("top of the sidebar, or press Command-T");
    expect(t).toContain("a folder named Daily");
    expect(cards.map((c) => c[1])).toEqual(["answer", "today"]);
    expect(section).toContain(card("today")![0]);
    expect(card("today")![0]).toContain('look="plain"');
  });

  it("claims only what the app does", () => {
    // A calendar button beside New Note on the iPhone and at the top of the Mac sidebar; File, Today's Note is Command-T.
    const compose = app("Views/ComposeButton.swift");
    expect(compose).toContain("/// Today's note in one press, beside New Note on the iPhone and at the top of the Mac sidebar,");
    expect(compose).toMatch(/TodayButton\(identifier: identifier\.replacingOccurrences\(of: "newNote", with: "today"\)\)[\s\S]{0,300}ComposeButton\(newNote: newNote\) \{ SwiftUI\.Label\("New Note"/);
    expect(app("Views/SidebarView.swift")).toContain('ToolbarItem { TodayButton(identifier: "sidebar.today")');
    expect(app("Views/RootView.swift")).toMatch(/Button\("Today\\u\{2019\}s Note"\) \{ todaysNote\?\.open\(\) \}\s*\.keyboardShortcut\("t"\)/);
    // Settings, Today's note, Template; titled with the date, the template's text under it, in a folder named Daily.
    expect(app("Views/SettingsHome.swift")).toContain('static let todaysNote = "Today\\u{2019}s note"');
    expect(app("Views/SettingsPages.swift")).toContain('Picker("Template", selection: $template)');
    const daily = app("Model/DailyNotes.swift");
    expect(daily).toContain('static let folderName = "Daily"');
    expect(daily).toContain("made too, the first time), with the date as its title and the template's text under it.");
    // Asked again the same day, it opens the same note.
    expect(daily).toContain("asking again doesn't make a second one.");
    expect(app("Views/SettingsView.swift")).toContain('static let openOnLaunch = "Open today\\u{2019}s note when Pinto starts"');
  });

  it("says what the AI does only as the template's prompt has it", () => {
    const prompt = JSON.parse(readFileSync(join(WEB, "content", "templates", "weekly-planner.json"), "utf8")).prompt.default as string;
    expect(prompt).toContain("On Sunday, or when I say it's a new week, remove the ticked items, move what's left on the days to Monday");
    expect(src).not.toContain("On Sunday it moves what's left to Monday.");
    expect(src).toContain("Say it's a new week and it moves what's left to Monday.");
  });

  it("keeps the new copy plain", () => {
    const copy = text(section + card("answer")![0]);
    expect(copy).not.toMatch(/[–—]|\bI\b|\bmy\b|\bme\b|iPad|Incredible|ChatGPT|Claude|\bAI\b/);
  });
});
