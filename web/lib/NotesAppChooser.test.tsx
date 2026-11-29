// @vitest-environment happy-dom
import { readFileSync } from "node:fs";
import path from "node:path";
import { act } from "react";
import { createRoot } from "react-dom/client";
import { renderToStaticMarkup } from "react-dom/server";
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { NotesAppChooser } from "./NotesAppChooser";
import { ALSO_PINTO, EMPTY, HEADING, PICKS, QUESTIONS, alsoPinto, pick, type Ai, type Answers, type Devices, type Kind } from "./notes-app-chooser";
import { SITE_EVENT } from "./open-in-app";
import { clickEvents, type SiteEvent } from "./posthog";

// Experiment B49 (29 Nov 2026): the chooser in the short answer of the best notes app for Mac post.
vi.mock("next/navigation", () => ({ usePathname: () => "/blog/best-notes-app-for-mac", useRouter: () => ({ push: () => {} }) }));

(globalThis as { IS_REACT_ACT_ENVIRONMENT?: boolean }).IS_REACT_ACT_ENVIRONMENT = true;
const SLUG = "best-notes-app-for-mac";
const WEB = process.cwd();
const page = readFileSync(path.join(WEB, "app", "blog", SLUG, "page.tsx"), "utf8");

const DEVICES: Devices[] = ["apple", "more"];
const AIS: Ai[] = ["weekly", "rarely"];
const KINDS: Kind[] = ["lists", "writing", "wiki", "team", "docs"];
const every = DEVICES.flatMap((devices) => AIS.flatMap((ai) => KINDS.map((kind) => ({ devices, ai, kind }))));

describe("the pick", () => {
  it("is the article's own advice for each of the 20 answer sets", () => {
    for (const a of every) {
      const want = a.kind === "team" ? "notion" : a.kind === "docs" ? "craft" : a.kind === "wiki" ? "obsidian_wiki"
        : a.devices === "more" ? (a.kind === "lists" ? "onenote" : "obsidian_writing")
        : a.ai === "weekly" ? "pinto" : a.kind === "lists" ? "apple_notes" : "bear";
      expect(pick(a), JSON.stringify(a)).toBe(want);
    }
  });

  it("is Pinto Notes only on Apple devices, for a reader who uses an AI most weeks, for lists or writing", () => {
    for (const a of every) {
      expect(pick(a) === "pinto", JSON.stringify(a)).toBe(a.devices === "apple" && a.ai === "weekly" && (a.kind === "lists" || a.kind === "writing"));
    }
  });

  it("waits for the answers that decide it, and no longer", () => {
    expect(pick({})).toBeNull();
    expect(pick({ devices: "apple", ai: "weekly" })).toBeNull();
    expect(pick({ kind: "lists" })).toBeNull();
    expect(pick({ kind: "lists", devices: "apple" })).toBeNull();
    expect(pick({ kind: "team" })).toBe("notion");
    expect(pick({ kind: "lists", devices: "more" })).toBe("onenote");
  });

  it("offers Pinto Notes second only where it runs and the reader uses an AI", () => {
    for (const a of every) {
      const p = pick(a);
      expect(alsoPinto(a, p), JSON.stringify(a)).toBe(p !== "pinto" && a.devices === "apple" && a.ai === "weekly");
    }
    expect(alsoPinto({ kind: "team" }, "notion")).toBe(false);
  });

  it("links every pick to a section of the post that exists", () => {
    for (const p of Object.values(PICKS)) expect(page, p.href).toContain(`id="${p.href.slice(1)}"`);
  });
});

describe("the words", () => {
  const words = [HEADING, EMPTY, ALSO_PINTO, ...Object.values(QUESTIONS).flatMap((q) => [q.label, ...q.options.map(([, t]) => t)]),
    ...Object.values(PICKS).flatMap((p) => [p.why, p.facts])];

  it("are plain: no dashes, no semicolons, no first person, no iPad, no encryption claim", () => {
    for (const w of words) {
      expect(w, w).not.toMatch(/[—–;]/);
      expect(w, w).not.toMatch(/\b(I|my|me|we|our)\b/i);
      expect(w, w).not.toMatch(/iPad|end-to-end|Incredible/i);
    }
  });

  it("name ChatGPT and Claude only in the question that asks about them, and say your AI elsewhere", () => {
    for (const w of words.filter((x) => x !== QUESTIONS.ai.label)) expect(w, w).not.toMatch(/ChatGPT|Claude/);
    expect(QUESTIONS.ai.label).toMatch(/ChatGPT or Claude/);
    expect(PICKS.pinto.why).toMatch(/your AI/i);
  });

  it("give Bear's price as the post does, from Bear's own page on 29 Nov 2026", () => {
    expect(PICKS.bear.facts).toContain("$3.99 a month or $39.99 a year");
    expect(page).toContain("$3.99 a month or $39.99 a");
    // Only the source comment that records the old price may still name it.
    expect(page.split("\n").filter((l) => /\$2\.99|\$29\.99/.test(l) && !l.trim().startsWith("//"))).toEqual([]);
  });
});

describe("the post", () => {
  it("has the chooser in its short answer in place of the answer card, and keeps the end card", () => {
    const answer = page.slice(page.indexOf("answer={"), page.indexOf("hero={"));
    expect(answer).toContain(`<NotesAppChooser slug="${SLUG}" />`);
    expect(page).not.toContain('position="answer"');
    expect(page).toContain(`<PostCta slug="${SLUG}" position="end"`);
  });

  it("no longer says Pinto Notes has no shared notes (sharing shipped in 1.4)", () => {
    expect(page).not.toMatch(/no shared notes/);
  });
});

let host: HTMLDivElement;
let sent: SiteEvent[];
const listen = (e: Event) => sent.push((e as CustomEvent<SiteEvent>).detail);
beforeEach(() => {
  sent = [];
  window.addEventListener(SITE_EVENT, listen);
  host = document.createElement("div");
  document.body.append(host);
  act(() => createRoot(host).render(<NotesAppChooser slug={SLUG} />));
});
afterEach(() => {
  window.removeEventListener(SITE_EVENT, listen);
  document.body.innerHTML = "";
});

const tap = (text: string) => act(() => { [...host.querySelectorAll("button")].find((b) => b.textContent === text)!.click(); });
const result = () => host.querySelector<HTMLElement>("[data-testid=chooser-result]")!;
const ctas = () => [...host.querySelectorAll<HTMLElement>("[data-cta]")];

describe("the chooser on the page", () => {
  it("renders the same for everyone before a tap: the questions and the empty line, no pick, no download", () => {
    const html = renderToStaticMarkup(<NotesAppChooser slug={SLUG} />);
    expect(html).toContain(HEADING);
    expect(html).toContain(EMPTY);
    expect(html).not.toContain('aria-pressed="true"');
    expect(html).not.toContain("data-cta");
  });

  it("shows Pinto Notes with the download for a reader it fits, and counts the pick once", () => {
    tap("Apple devices only"); tap("Most weeks"); tap("Lists and quick notes");
    expect(result().dataset.pick).toBe("pinto");
    expect(result().textContent).toContain(PICKS.pinto.why);
    const actions = ctas().map((a) => [a.dataset.ctaPosition, a.dataset.ctaAction]);
    expect(actions).toEqual([["chooser", "download_mac"], ["chooser", "app_store"], ["chooser", "send_link"]]);
    tap("Long writing");
    expect(sent).toEqual([{ event: "blog_chooser_picked", properties: { path: "/", slug: SLUG, pick: "pinto", devices: "apple", ai: "weekly" }, leaves: false }]);
  });

  it("shows another app with a link to its section and no download for a reader Pinto Notes doesn't fit", () => {
    tap("Windows or Android too"); tap("Long writing");
    expect(result().dataset.pick).toBe("obsidian_writing");
    expect(result().querySelector("a")!.getAttribute("href")).toBe("#obsidian");
    expect(ctas()).toEqual([]);
    tap("Rarely or never"); tap("Apple devices only"); tap("Lists and quick notes");
    expect(result().dataset.pick).toBe("apple_notes");
    expect(ctas()).toEqual([]);
    // Each pick on the way is counted once: Obsidian, then Bear (Apple devices, long writing), then Apple Notes.
    expect(sent.map((e) => e.properties.pick)).toEqual(["obsidian_writing", "bear", "apple_notes"]);
  });

  it("adds Pinto Notes as the second option for an AI reader on Apple devices whose pick is another app", () => {
    tap("Team projects");
    expect(host.querySelector("[data-testid=chooser-also]")).toBeNull();
    tap("Apple devices only"); tap("Most weeks");
    expect(result().dataset.pick).toBe("notion");
    expect(host.querySelector("[data-testid=chooser-also]")!.textContent).toContain(ALSO_PINTO);
    expect(ctas().length).toBe(3);
  });

  it("sends its downloads as blog_cta_clicked with position chooser", () => {
    tap("Apple devices only"); tap("Most weeks"); tap("Long writing");
    const app = ctas().find((a) => a.dataset.ctaAction === "app_store")!;
    const events = clickEvents(app, new URL("https://pintonotes.com/blog/best-notes-app-for-mac"));
    expect(events.find((e) => e.event === "blog_cta_clicked")?.properties).toMatchObject({ slug: SLUG, position: "chooser", action: "app_store" });
  });
});
