import { readFileSync } from "node:fs";
import { join } from "node:path";
import { describe, expect, it } from "vitest";

// Experiment B62 (7 Dec 2026, blog-growth research/workout-log-deep-pass-2026-12-07.md): on the workout log post, 5 of 7
// entrants in 28 days were on an iPhone, the longest stay was 22 s, 1 copied the template and none clicked the card. The card
// and the Pinto side sold the log only through an AI ("Tell your AI what you lifted"). The searches show gym apps that lead
// with what you lifted last time and records found for you. The Pinto workout log does both with no AI: Today shows the next
// workout with last time's sets, Start opens the session filled in with them, and Log session names a new best.
const WEB = process.cwd();
const SLUG = "apple-notes-workout-log-template";
const src = readFileSync(join(WEB, "app", "blog", SLUG, "page.tsx"), "utf8");
const page = src.replace(/^\s*\/\/.*$/gm, "");
const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(page)?.[0] ?? "";
const cards = [...page.matchAll(/<PostCta slug="apple-notes-workout-log-template" position="([\w-]+)"[^>]*title="([^"]+)"[^>]*>([\s\S]*?)<\/PostCta>/g)];
const APP = join(WEB, "content", "templates", "workout-log.app");
const app = (f: string) => readFileSync(join(APP, f), "utf8");
const text = (s: string) => s.replace(/<[^>]+>/g, " ").replace(/&apos;/g, "'").replace(/\s+/g, " ").trim();
const pintoLine = /pinto=\{\{[^}]*?line: "([^"]+)"/.exec(page)?.[1] ?? "";
const lastAnswer = /Is there a workout log that keeps my bests for me\?", a: \[\s*"([^"]+)"/.exec(page)?.[1] ?? "";

describe("the workout log post sells last time's weights, with no AI (B62)", () => {
  it("says it on the one answer card (a phone shows it above the template)", () => {
    expect(cards.map((c) => c[1])).toEqual(["answer"]);
    const [whole, , title, body] = cards[0];
    expect(answer).toContain(whole);
    expect(title).toBe("Want last time's weights filled in?");
    expect(text(body)).toBe("Pinto Notes' free workout log opens your next workout with the sets you did last time. Change a number, tap Log session, and it tells you when you set a new best.");
    expect(text(body)).not.toMatch(/\bAI\b|ChatGPT|Claude/);
    expect(page).not.toContain("Want your bests spotted for you?");
  });

  it("says the same on the Pinto side and in the last answer, with the AI second", () => {
    expect(pintoLine).toBe("Opens your next workout with last time's weights, and works out your bests. Your AI can log a session too.");
    expect(lastAnswer).toContain("Tap Start and your next workout opens with the sets you did last time.");
    expect(lastAnswer).toContain("Your AI can log a session for you too");
    expect(page).not.toMatch(/Tell your AI what you lifted|Tell ChatGPT or Claude/);
  });

  it("claims only what the workout log app does", () => {
    const today = app("src/screens/today.tsx");
    expect(today).toContain('`Last: ${setText(top, ex.kind, u)}`');
    expect(today).toContain("<PrimaryButton onClick={() => setEditing(blank(sessions, showing, now))}>Start {showing.name}</PrimaryButton>");
    const sheet = app("src/components/session-sheet.tsx");
    expect(sheet).toContain('{isNew ? "Log session" : "Save"}');
    expect(sheet).toContain("offerUndo(`Logged ${s.name}.${bests.length ? ` New best: ${bests.join(\", \")}.` : \"\"}`");
    const docs = app("docs/README.md");
    expect(docs).toContain("Start opens the session filled in with the plan's exercises and the sets each had last time");
    expect(docs).toContain("The person is in control without the AI: log, edit and delete sessions");
    const tests = app("tests/app.test.tsx");
    expect(tests).toContain('expect(screen.getByText("Last: 95 kg × 5")).toBeInTheDocument()');
    expect(tests).toContain('expect(await screen.findByText("Logged Legs. New best: Squat.")).toBeInTheDocument()');
  });

  it("leaves the title, the description and the template alone", () => {
    expect(src).toContain('postMetadata("apple-notes-workout-log-template", { title: "Apple Notes workout log template, with your bests" })');
    expect(src).toContain("const TEMPLATE = `# Workout log, week of 23 November");
    expect(src).toContain('<Keep title="Workout log for Apple Notes" text={TEMPLATE} fold={10}');
  });

  it("keeps the new copy plain", () => {
    const copy = [cards[0][2], text(cards[0][3]), pintoLine, lastAnswer].join(" ");
    expect(copy).not.toMatch(/[–—]|\bI\b|\bmy\b|\bme\b|iPad|Incredible|ChatGPT|Claude/);
  });
});
