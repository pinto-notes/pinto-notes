// @vitest-environment happy-dom
import { readFileSync } from "node:fs";
import { join } from "node:path";
import { createElement } from "react";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { afterEach, describe, expect, it, vi } from "vitest";
import { Keep } from "./PostParts";

// Experiment B55 (2 Dec 2026, blog-growth research/todo-list-deep-pass-2026-12-02.md): on the to-do list post, 3 of 6
// entrants in 28 days copied the list, 2 of them on an iPhone 2 and 7 seconds after landing, and none tapped a card. On
// iPhone, Notes pastes a web Copy as plain text, marks and all (B39), and the note saying so sat under the box, past the
// fold. Now the moment after Copy says it on an iPhone, with the one thing Pinto Notes does there that Notes doesn't:
// the same pasted text becomes a checklist. The answer card and the side-by-side are unchanged, so they read apart by position.
(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;
const WEB = process.cwd();
const REPO = join(WEB, "..");
const SLUG = "apple-notes-to-do-list-template";
const src = readFileSync(join(WEB, "app", "blog", SLUG, "page.tsx"), "utf8");
const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(src)?.[0] ?? "";
const cards = [...src.matchAll(/<PostCta slug="apple-notes-to-do-list-template" position="([\w-]+)"[\s\S]*?<\/PostCta>/g)];
const copied = cards.find((c) => c[1] === "copied")?.[0] ?? "";
const panel = /copied=\{<div className="pi-ios-only">([\s\S]*?)<\/div>\} \/>/.exec(src)?.[1] ?? "";
const app = (f: string) => readFileSync(join(REPO, "Pane", f), "utf8");

afterEach(() => { document.body.innerHTML = ""; vi.useRealTimers(); });

describe("the to-do list post's copied panel (B55)", () => {
  it("keeps the answer card word for word, under the template and above the side-by-side", () => {
    expect(answer).toContain('<PostCta slug="apple-notes-to-do-list-template" position="answer" title="Want a to-do list that plans your week?">');
    expect(answer).toContain("<p>In Pinto Notes&apos; free weekly planner, tell your AI what&apos;s on and it puts each task under its day. Ask, and it moves what&apos;s left to today.</p>");
    expect(answer.indexOf("<Keep")).toBeLessThan(answer.indexOf('position="answer"'));
    expect(answer.indexOf('position="answer"')).toBeLessThan(answer.indexOf("<SideBySide"));
  });

  it("puts a second card, position copied, inside the template's copied panel, for an iPhone only", () => {
    expect(cards.map((c) => c[1])).toEqual(["copied", "answer"]);
    expect(panel).toContain(copied);
    const keep = answer.slice(answer.indexOf("<Keep"), answer.indexOf('position="answer"'));
    expect(keep).toContain('copied={<div className="pi-ios-only">');
    expect(copied).toMatch(/title="Copied\. [^"]+\?"/);
    // No stock picture: the panel opens right under the Copy button, so it stays short.
    expect(copied).toContain('look="plain"');
  });

  it("says what Notes on iPhone does with the paste in the paste note's own words", () => {
    const parts = readFileSync(join(WEB, "lib", "PostParts.tsx"), "utf8");
    expect(parts).toContain("On iPhone, Notes pastes it as plain text, with the # and - [ ] marks and no checkboxes.");
    expect(copied).toContain("Notes on iPhone pastes it with the # and - [ ] marks and no checkboxes.");
  });

  it("claims only what Pinto Notes does with the same paste", () => {
    expect(copied).toMatch(/Pinto Notes pastes the same text as a to-do list with checkboxes, and ticked tasks drop to the bottom\./);
    // A plain-text paste on iPhone goes in as it is: the rich paste is only for RTF and HTML.
    const editor = app("Editor/MarkdownEditor.swift");
    const paste = editor.slice(editor.indexOf("override func paste(_ sender: Any?) {\n        let pb = UIPasteboard.general"));
    expect(paste.slice(0, 1400)).toMatch(/if let md = RichPaste\.markdownFromPasteboard\(\) \{[\s\S]*?\}\s*super\.paste\(sender\)/);
    expect(app("Model/RichPaste.swift")).toContain("nil when the pasteboard holds plain text only, so the normal paste runs.");
    // A note is Markdown: "- [ ] " is drawn as a checkbox, and ticked items sink unless turned off.
    expect(app("Editor/DecoratedLayoutFragment.swift")).toContain('The list marker ("- [ ] ") is drawn as the circle or bullet');
    expect(app("Editor/EditorController.swift")).toMatch(/static var on: Bool \{ store\.object\(forKey: key\) as\? Bool \?\? true \}/);
  });

  it("opens the panel only after a copy, and keeps it open after the button stops saying Copied", async () => {
    const clipboard: string[] = [];
    Object.defineProperty(navigator, "clipboard", { configurable: true, value: { writeText: async (t: string) => { clipboard.push(t); } } });
    const host = document.createElement("div");
    document.body.append(host);
    const text = "# To-do list\n\n## Today\n- [ ] Pay the electricity bill\n";
    act(() => createRoot(host).render(createElement(Keep, { title: "To-do list for Apple Notes", text, copied: createElement("p", null, "Panel") })));
    const button = host.querySelector<HTMLButtonElement>("button[data-event=blog_copy_clicked]")!;
    expect(host.querySelector("[data-copied-panel]")?.textContent).toBe("Panel");
    expect(button.closest("[data-keep]")).not.toBeNull();
    expect(button.hasAttribute("data-copied")).toBe(false);
    vi.useFakeTimers();
    await act(async () => { button.click(); await Promise.resolve(); });
    expect(clipboard).toEqual([text]);
    expect(button.hasAttribute("data-copied")).toBe(true);
    await act(async () => { vi.advanceTimersByTime(2500); });
    expect(button.hasAttribute("data-done")).toBe(false);
    expect(button.hasAttribute("data-copied")).toBe(true);
    // The CSS that hides the panel until then.
    const css = readFileSync(join(WEB, "lib", "post-parts.module.css"), "utf8");
    expect(css).toContain(".copied { display: none; }");
    expect(css).toContain(".keep:has(button[data-copied]) .copied { display: block; }");
  });

  it("leaves a template without a panel as it was", () => {
    const host = document.createElement("div");
    document.body.append(host);
    act(() => createRoot(host).render(createElement(Keep, { title: "List", text: "One\nTwo" })));
    expect(host.querySelector("[data-copied-panel]")).toBeNull();
  });

  it("keeps the new copy plain: no dashes, no first person, no iPad, no AI by name", () => {
    expect(panel).not.toMatch(/[–—]|\bI\b|\bmy\b|\bme\b|iPad|Incredible|ChatGPT|Claude|\bAI\b/);
  });
});
