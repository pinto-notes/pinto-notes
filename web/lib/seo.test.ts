import { existsSync, readFileSync, readdirSync } from "node:fs";
import { describe, expect, it } from "vitest";
import nextConfig from "../next.config";
import robots from "../app/robots";
import sitemap from "../app/sitemap";
import { MCP_URL, WHAT_IT_IS } from "./facts";
import { postShots } from "./post-images";
import { APP_STORE_LIVE, DEFAULT_SHARE_IMAGE, pageMetadata } from "./site";
import { feedXml } from "./feed";
import { llmsFullTxt, llmsTxt } from "./llms";
import { REMOVED_POSTS } from "./removed-posts";
import { SHELVES } from "./more-answers";
import { FEATURED, FIRST_PAGE, FOLD, PER_PAGE, categories, categoryAnchor, categoryPath, morePosts, newestFirst, pageCount, pageOf, pagePath, posts, published } from "./posts";

const INDEX_FOLDERS = ["answers", "page", "category", "feed.xml"];

const postSource = (slug: string) => readFileSync(new URL(`../app/blog/${slug}/page.tsx`, import.meta.url), "utf8");

describe("search and AI crawlers", () => {
  it("lets the AI search and assistant crawlers in by name", () => {
    const agents = (robots().rules as { userAgent?: string | string[] }[]).flatMap((r) => r.userAgent ?? []);
    for (const bot of ["GPTBot", "OAI-SearchBot", "ChatGPT-User", "ClaudeBot", "Claude-User", "PerplexityBot", "Google-Extended"]) {
      expect(agents).toContain(bot);
    }
  });

  it("lists published posts in the sitemap, and never drafts", () => {
    const urls = sitemap().map((e) => e.url);
    expect(urls).toContain("https://pintonotes.com/blog");
    expect(urls.some((u) => new URL(u).pathname.startsWith("/guides"))).toBe(false);
    for (const p of posts) expect(urls.includes(`https://pintonotes.com/blog/${p.slug}`)).toBe(!p.draft);
  });

  it("lists every capture a post shows in the image sitemap, each with alt text and a file", () => {
    const entries = sitemap();
    for (const p of published()) {
      const src = postSource(p.slug);
      // Every figure names its capture from SHOTS, so the sitemap can find it.
      expect([...src.matchAll(/<Figure\b/g)].length, p.slug).toBe([...src.matchAll(/<Figure\s+shot=\{SHOTS\.\w+\}/g)].length);
      const shots = postShots(p.slug);
      const images = entries.find((e) => e.url === `https://pintonotes.com/blog/${p.slug}`)?.images ?? [];
      expect(shots.length, p.slug).toBeGreaterThan(0);
      for (const s of shots) {
        expect(s, p.slug).toBeDefined();
        expect(images, p.slug).toContain(`https://pintonotes.com${s.src}`);
        expect(s.alt.trim(), s.src).not.toBe("");
        expect(existsSync(new URL(`../public${s.src}`, import.meta.url)), s.src).toBe(true);
      }
    }
  });

  it("gives every card picture short alt text", () => {
    for (const p of published()) {
      expect(p.thumb.alt.trim(), p.slug).not.toBe("");
      expect(p.thumb.alt.length, p.slug).toBeLessThanOrEqual(100);
    }
  });

  it("sends the old /guides addresses to the blog for good", async () => {
    const redirects = await nextConfig.redirects!();
    expect(redirects).toContainEqual({ source: "/guides", destination: "/blog", permanent: true });
    expect(redirects).toContainEqual({ source: "/guides/:slug", destination: "/blog/:slug", permanent: true });
  });

  it("sends a stray-ampersand address to the home page for good, and nothing else", async () => {
    // The matcher Next.js itself compiles redirect sources with (it ships without types).
    const compiled = "next/dist/compiled/path-to-regexp";
    const { pathToRegexp } = (await import(compiled)) as { pathToRegexp: (source: string, keys: unknown[]) => RegExp };
    const redirect = (await nextConfig.redirects!()).find((r) => r.destination === "/" && !r.has);
    expect(redirect?.permanent).toBe(true);
    const re = pathToRegexp(redirect!.source, []);
    for (const path of ["/&", "/&amp;", "/&utm_source=x&utm_medium=y"]) expect(re.test(path), path).toBe(true);
    for (const path of ["/", "/blog", "/blog/a&b", "/n/x&y"]) expect(re.test(path), path).toBe(false);
  });

  it("writes /llms.txt with the one-line description, the MCP address and the published posts only", () => {
    const txt = llmsTxt();
    expect(txt.startsWith(`# Pinto Notes\n\n> ${WHAT_IT_IS}`)).toBe(true);
    expect(txt).toContain(MCP_URL);
    expect(txt).not.toMatch(/incredible/i);
    expect(txt).toContain("https://emilwagman.com");
    for (const p of posts) expect(txt.includes(`/blog/${p.slug})`)).toBe(!p.draft);
    expect(llmsFullTxt()).toContain("`edit` (destructive)");
  });
});

describe("the blog", () => {
  it("has a page for every post, and no folder under /blog that isn't a post or the index's pages", () => {
    for (const p of posts) expect(existsSync(new URL(`../app/blog/${p.slug}/page.tsx`, import.meta.url))).toBe(true);
    const folders = readdirSync(new URL("../app/blog", import.meta.url), { withFileTypes: true }).filter((d) => d.isDirectory()).map((d) => d.name);
    expect(folders.sort()).toEqual([...posts.map((p) => p.slug), ...INDEX_FOLDERS].sort());
    // A post can never take the index's addresses.
    for (const f of INDEX_FOLDERS) expect(posts.some((p) => p.slug === f)).toBe(false);
  });

  it("takes each post's metadata from its entry, so drafts are noindex", () => {
    for (const p of posts) expect(postSource(p.slug)).toMatch(new RegExp(`postMetadata\\("${p.slug}"`));
  });

  it("gives every post a real capture that exists, with alt text and its size", () => {
    for (const p of posts) {
      expect(existsSync(new URL(`../public${p.image.src}`, import.meta.url))).toBe(true);
      expect(p.image.alt.length).toBeGreaterThan(20);
      expect(p.image.width * p.image.height).toBeGreaterThan(0);
    }
  });

  it("gives every published post its own card picture: a different ground and capture, from files that exist", () => {
    const pub = published();
    expect(new Set(pub.map((p) => p.thumb.ground)).size).toBe(pub.length);
    expect(new Set(pub.map((p) => p.thumb.src)).size).toBe(pub.length);
    for (const p of posts) expect(existsSync(new URL(`../public${p.thumb.src}`, import.meta.url)), p.thumb.src).toBe(true);
  });

  it("never repeats a post's cover inside the post (the cover already shows at the top)", () => {
    for (const p of published()) {
      if (!p.thumb.art) continue;
      const cover = p.thumb.src.replace(/\.webp$/, "");
      expect(postSource(p.slug).includes(`"${cover}"`), p.slug).toBe(false);
    }
  });

  it("crops card pictures sharp enough for 2x screens (at least 640 px wide for a card about 330 px wide)", () => {
    for (const p of published()) expect(p.thumb.width, p.slug).toBeGreaterThanOrEqual(640);
  });

  it("links every published post to two to six other posts in its text, and never to a draft", () => {
    const drafts = posts.filter((p) => p.draft).map((p) => p.slug);
    for (const p of published()) {
      const linked = new Set([...postSource(p.slug).matchAll(/href="\/blog\/([a-z0-9-]+)"/g)].map((m) => m[1]).filter((s) => s !== p.slug));
      expect(linked.size, p.slug).toBeGreaterThanOrEqual(2);
      expect(linked.size, p.slug).toBeLessThanOrEqual(6);
      for (const d of drafts) expect(linked.has(d), `${p.slug} links draft ${d}`).toBe(false);
    }
  });

  it("offers two more posts to read, never the post itself or a draft", () => {
    for (const p of published()) {
      const more = morePosts(p.slug);
      expect(more).toHaveLength(2);
      expect(more.every((m) => m.slug !== p.slug && !m.draft)).toBe(true);
    }
  });

  it("gives every published post a unique search title of at most 60 characters and a unique description of 70 to 160", () => {
    const pub = published();
    const searchTitle = (slug: string, title: string) => postSource(slug).match(/postMetadata\("[^"]+", \{\s*title: "([^"]+)"/)?.[1] ?? `${title} · Pinto Notes`;
    const titles = pub.map((p) => searchTitle(p.slug, p.title));
    for (const [i, t] of titles.entries()) expect(t.length, pub[i].slug).toBeLessThanOrEqual(60);
    for (const p of pub) {
      expect(p.description.length, p.slug).toBeLessThanOrEqual(160);
      expect(p.description.length, p.slug).toBeGreaterThanOrEqual(70);
      expect(p.updated >= p.date, p.slug).toBe(true);
    }
    expect(new Set(titles).size).toBe(pub.length);
    expect(new Set(pub.map((p) => p.description)).size).toBe(pub.length);
  });

  it("never asks the same FAQ question on two posts or on the help page", () => {
    const seen = new Map<string, string>();
    const sources = [...published().map((p) => [p.slug, postSource(p.slug)] as const), ["help", readFileSync(new URL("../app/help/questions.ts", import.meta.url), "utf8")] as const];
    for (const [where, src] of sources) {
      for (const m of src.matchAll(/\bq: "([^"]+)"/g)) {
        const q = m[1].toLowerCase().replace(/[?.]$/, "");
        expect(seen.get(q), `"${m[1]}" on ${where}`).toBeUndefined();
        seen.set(q, where);
      }
    }
  });

  it("only offers categories that have posts", () => {
    for (const c of categories()) expect(published().some((p) => p.category === c)).toBe(true);
  });
});

// Experiment B53 (1 Dec 2026, blog-growth EXPERIMENTS.md): the habit tracker post sat at about 7.5 for "habit tracker apple
// notes" and "apple notes habit tracker". The posts that fit link in once each with the searched words, the answers page asks
// the question with them, and the post answers that question in two sentences at the top.
describe("links into the habit tracker post (B53)", () => {
  const HABIT = "apple-notes-habit-tracker";
  const FROM = [
    "apple-notes-checklist-template", "apple-notes-75-hard-template", "apple-notes-new-year-resolution-template",
    "iphone-notes-goals-template", "apple-notes-bullet-journal-template", "apple-notes-journal-template",
    "apple-notes-mood-tracker", "apple-notes-templates",
  ];

  it("come once from each post that fits, with the words people search", () => {
    for (const slug of FROM) {
      const links = [...postSource(slug).matchAll(new RegExp(`<a href="/blog/${HABIT}">([^<]+)</a>`, "g"))].map((m) => m[1]);
      expect(links, slug).toHaveLength(1);
      expect(links[0], slug).toMatch(/^(Apple Notes habit tracker|habit tracker in Apple Notes)$/);
    }
  });

  it("asks the searched question on the answers page", () => {
    const ask = SHELVES.flatMap((s) => s.items).find((i) => i.slug === HABIT)?.ask;
    expect(ask).toBe("Can you make a habit tracker in Apple Notes?");
  });

  it("answers the question in two sentences at the top of the post, before the template", () => {
    const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(postSource(HABIT))?.[0] ?? "";
    const m = /^answer=\{<>\s*<h2 id="can-you">Can you make a habit tracker in Apple Notes\?<\/h2>\s*<p>([^<]+)<\/p>\s*<Keep /.exec(answer);
    expect(m).not.toBeNull();
    const text = m![1].replace(/&apos;/g, "'");
    expect(text.match(/[.!?](\s|$)/g)).toHaveLength(2);
    expect(text).toMatch(/^Yes/);
  });

  it("names Apple's buttons and menus as Apple's guides do", () => {
    const src = postSource(HABIT);
    expect(src).toContain("tap the Checklist button");
    expect(src).toContain("Automatically sort checked items in Notes settings");
    expect(src).toContain("Settings, Apps, Notes, Sort Checked Items");
    expect(src).toContain('steps: ["File", "Pin Note"]');
    expect(src).toContain('steps={["File", "Duplicate Note"]}');
    expect(src).toContain('steps: ["Format", "More", "Uncheck All"]');
    expect(src).not.toMatch(/checklist button|Move Checked/);
  });
});

// Experiment B54 (2 Dec 2026, blog-growth EXPERIMENTS.md): the grocery list post sat at about 9.5, with "apple notes shopping
// list" at 10.7. The posts that fit link in once each with the searched words, the answers page asks the question with them,
// and the post answers that question in two sentences at the top.
describe("links into the grocery list post (B54)", () => {
  const GROCERY = "apple-notes-grocery-list-template";
  const FROM = [
    "apple-notes-meal-planner-template", "iphone-notes-meal-plan-template", "apple-notes-recipe-template",
    "apple-notes-packing-list-template", "apple-notes-to-do-list-template", "apple-notes-checklist-template",
  ];

  it("come once from each post that fits, with the words people search", () => {
    for (const slug of FROM) {
      const links = [...postSource(slug).matchAll(new RegExp(`<a href="/blog/${GROCERY}">([^<]+)</a>`, "g"))].map((m) => m[1]);
      expect(links, slug).toHaveLength(1);
      expect(links[0], slug).toMatch(/^(Apple Notes shopping list|grocery list in Apple Notes)$/);
    }
  });

  it("asks the searched question on the answers page", () => {
    const ask = SHELVES.flatMap((s) => s.items).find((i) => i.slug === GROCERY)?.ask;
    expect(ask).toBe("How do you make a shopping list in Apple Notes?");
  });

  it("answers the question in two sentences at the top of the post, before the template", () => {
    const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(postSource(GROCERY))?.[0] ?? "";
    const m = /^answer=\{<>\s*<h2 id="make-one">How do you make a shopping list in Apple Notes\?<\/h2>\s*<p>([^<]+)<\/p>\s*<Keep /.exec(answer);
    expect(m).not.toBeNull();
    const text = m![1].replace(/&apos;/g, "'");
    expect(text.match(/[.!?](\s|$)/g)).toHaveLength(2);
  });

  it("names Apple's buttons and menus as Apple's guides do", () => {
    const src = postSource(GROCERY);
    expect(src).toContain("tap the Checklist button");
    expect(src).toContain("Automatically sort checked items in Notes settings");
    expect(src).toContain("Settings, Apps, Notes, Sort Checked Items");
    expect(src).toContain('steps: ["File", "Pin Note"]');
    expect(src).toContain('steps: ["Share", "Share a Link"]');
    expect(src).toContain('steps: ["Collaborate", "Manage Shared Note", "Add Participant"]');
    expect(src).toContain('steps: ["Format", "More", "Uncheck All"]');
    expect(src).toContain('steps: ["Double-tap an item", "Checklist", "Uncheck All"]');
    expect(src).not.toMatch(/checklist button|Move Checked|ChatGPT or Claude what/);
  });
});

// Experiment B56 (3 Dec 2026, blog-growth EXPERIMENTS.md): the checklist post sat at about 9.8, and its searchers ask how to
// make a checklist in Notes ("apple notes checklist", "how to make a checklist in notes"). The posts that fit link in once
// each with the searched words, the answers page asks the question, and the post answers it in two sentences at the top.
describe("links into the checklist post (B56)", () => {
  const CHECKLIST = "apple-notes-checklist-template";
  const FROM = [
    "apple-notes-to-do-list-template", "apple-notes-packing-list-template", "apple-notes-grocery-list-template",
    "apple-notes-habit-tracker", "apple-notes-daily-planner-template", "apple-notes-75-hard-template",
  ];

  it("come once from each post that fits, with the words people search, in a sentence of their own", () => {
    for (const slug of FROM) {
      const src = postSource(slug);
      const links = [...src.matchAll(new RegExp(`<a href="/blog/${CHECKLIST}">([^<]+)</a>`, "g"))].map((m) => m[1]);
      expect(links, slug).toHaveLength(1);
      expect(links[0], slug).toMatch(/^(checklist in Apple Notes|make a checklist in Notes)$/);
      const line = src.split("\n").find((l) => l.includes(`/blog/${CHECKLIST}"`)) ?? "";
      expect(line, slug).not.toContain("More for Apple Notes");
    }
  });

  it("asks the searched question on the answers page", () => {
    const ask = SHELVES.flatMap((s) => s.items).find((i) => i.slug === CHECKLIST)?.ask;
    expect(ask).toBe("How do you make a checklist in Apple Notes?");
  });

  it("answers the question in two sentences at the top of the post, before the template", () => {
    const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(postSource(CHECKLIST))?.[0] ?? "";
    const m = /^answer=\{<>\s*<h2 id="make-one">How do you make a checklist in Apple Notes\?<\/h2>\s*<p>([^<]+)<\/p>\s*<Keep /.exec(answer);
    expect(m).not.toBeNull();
    const text = m![1].replace(/&apos;/g, "'");
    expect(text.match(/[.!?](\s|$)/g)).toHaveLength(2);
    expect(text).toContain("tap the Checklist button");
    expect(text).toContain("choose Format, Checklist, or press Shift-Command-L");
  });

  it("names Apple's buttons, menus and settings as Apple does, with nothing unconfirmed", () => {
    const src = postSource(CHECKLIST);
    expect(src).toContain("tap the Checklist button");
    expect(src).toContain("select Automatically sort checked items in Notes settings");
    expect(src).toContain("Settings, Apps, Notes, Sort Checked Items");
    expect(src).toContain("Format, More, Move Checked to Bottom");
    expect(src).toContain('steps: ["Format", "More", "Uncheck All"]');
    expect(src).toContain('steps: ["Double-tap an item", "Checklist", "Uncheck All"]');
    const page = src.replace(/^\s*\/\/.*$/gm, "");
    expect(page).not.toMatch(/checklist button|Move Checked Items|Notes asks the first time|ChatGPT or Claude/);
  });
});

// Experiment B58 (4 Dec 2026, blog-growth EXPERIMENTS.md): the packing list post sat at about 9.9 for "apple notes packing
// list (template)" and "iphone notes packing list". The posts that fit link in once each with the searched words, the
// answers page asks the question, and the post answers it in two sentences at the top.
describe("links into the packing list post (B58)", () => {
  const PACKING = "apple-notes-packing-list-template";
  const FROM = [
    "apple-notes-trip-planner-template", "iphone-notes-travel-itinerary-template", "apple-notes-checklist-template",
    "apple-notes-wishlist-template", "iphone-notes-christmas-list", "apple-notes-grocery-list-template",
  ];

  it("come once from each post that fits, with the words people search, in a sentence of their own", () => {
    for (const slug of FROM) {
      const src = postSource(slug);
      const links = [...src.matchAll(new RegExp(`<a href="/blog/${PACKING}">([^<]+)</a>`, "g"))].map((m) => m[1]);
      expect(links, slug).toHaveLength(1);
      expect(links[0], slug).toMatch(/^(Apple Notes packing list|packing list in Apple Notes)$/);
      const line = src.split("\n").find((l) => l.includes(`/blog/${PACKING}"`)) ?? "";
      expect(line, slug).not.toContain("More for Apple Notes");
    }
  });

  it("leaves the templates hub alone", () => {
    expect(postSource("apple-notes-templates")).not.toMatch(/packing list in Apple Notes|Apple Notes packing list<\/a>/);
  });

  it("asks the searched question on the answers page", () => {
    const ask = SHELVES.flatMap((s) => s.items).find((i) => i.slug === PACKING)?.ask;
    expect(ask).toBe("How do you make a packing list in Apple Notes?");
  });

  it("answers the question in two sentences at the top of the post, before the template", () => {
    const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(postSource(PACKING))?.[0] ?? "";
    const m = /^answer=\{<>\s*<h2 id="make-one">How do you make a packing list in Apple Notes\?<\/h2>\s*<p>([^<]+)<\/p>\s*<Keep /.exec(answer);
    expect(m).not.toBeNull();
    const text = m![1].replace(/&apos;/g, "'");
    expect(text.match(/[.!?](\s|$)/g)).toHaveLength(2);
    expect(text).toContain("checklist");
    expect(text).toContain("Uncheck All");
  });

  it("names Apple's buttons, menus and settings as Apple does, with nothing unconfirmed", () => {
    const src = postSource(PACKING);
    expect(src).toContain("tap the Checklist button");
    expect(src).toContain("click the Checklist button");
    expect(src).toContain("select Automatically sort checked items in Notes settings");
    expect(src).toContain("Settings, Apps, Notes, Sort Checked Items");
    expect(src).toContain("Format, More, Move Checked to Bottom");
    expect(src).toContain('steps: ["File", "Pin Note"]');
    expect(src).toContain('steps: ["Format", "More", "Uncheck All"]');
    expect(src).toContain('steps: ["Double-tap an item", "Checklist", "Uncheck All"]');
    expect(src).toContain("then Share a Link");
    expect(src).toContain("Manage Shared Note, then Add Participant");
    const page = src.replace(/^\s*\/\/.*$/gm, "");
    expect(page).not.toMatch(/checklist button|Move Checked Items|Notes asks the first time|ChatGPT or Claude|Share button, then Collaborate/);
  });
});

// Experiment B61 (5 Dec 2026, blog-growth EXPERIMENTS.md): the journal post sat at about 9.5 for "apple notes journal
// template", "iphone notes journal" and "journaling in apple notes". The posts that fit link in once each with the searched
// words, the answers page asks the question, the post answers it in two sentences at the top, and Pinto's today's note is
// named as the app names it.
describe("links into the journal post (B61)", () => {
  const JOURNAL = "apple-notes-journal-template";
  const FROM = [
    "apple-notes-bullet-journal-template", "apple-notes-mood-tracker", "apple-notes-habit-tracker",
    "apple-notes-new-year-resolution-template", "iphone-notes-goals-template", "apple-notes-planner-template",
  ];

  it("come once from each post that fits, with the words people search, in a sentence of their own", () => {
    for (const slug of FROM) {
      const src = postSource(slug);
      const links = [...src.matchAll(new RegExp(`<a href="/blog/${JOURNAL}">([^<]+)</a>`, "g"))].map((m) => m[1]);
      expect(links, slug).toHaveLength(1);
      expect(links[0], slug).toMatch(/^(Apple Notes journal|journal in Apple Notes)$/);
      const line = src.split("\n").find((l) => l.includes(`/blog/${JOURNAL}"`)) ?? "";
      expect(line, slug).not.toContain("More for Apple Notes");
    }
  });

  it("leaves the templates hub alone, and links back to the bullet journal once", () => {
    expect(postSource("apple-notes-templates")).not.toMatch(/journal in Apple Notes|Apple Notes journal<\/a>/);
    expect(postSource(JOURNAL).match(/href="\/blog\/apple-notes-bullet-journal-template"/g)).toHaveLength(1);
  });

  it("asks the searched question on the answers page", () => {
    const ask = SHELVES.flatMap((s) => s.items).find((i) => i.slug === JOURNAL)?.ask;
    expect(ask).toBe("How do you keep a journal in Apple Notes?");
  });

  it("answers the question in two sentences at the top of the post, before the template", () => {
    const answer = /answer=\{<>[\s\S]*?<\/>\}/.exec(postSource(JOURNAL))?.[0] ?? "";
    const m = /^answer=\{<>\s*<h2 id="keep-one">How do you keep a journal in Apple Notes\?<\/h2>\s*<p>([^<]+)<\/p>\s*<Keep /.exec(answer);
    expect(m).not.toBeNull();
    const text = m![1].replace(/&apos;/g, "'");
    expect(text.match(/[.!?](\s|$)/g)).toHaveLength(2);
    expect(text).toContain("one running note");
    expect(text).toContain("new note each day");
    expect(text).toContain("lock the note");
    expect(text).toContain("pin it");
  });

  it("names Apple's buttons as Apple's guides do, and claims no calendar or locked tags", () => {
    const src = postSource(JOURNAL);
    expect(src).toContain('steps: ["File", "Pin Note"]');
    expect(src).toContain('steps: ["Touch and hold the note", "Pin Note"]');
    expect(src).toContain('steps: ["More button", "Lock Note"]');
    expect(src).toContain('steps: ["Open the note", "Note Actions button", "Lock"]');
    const page = src.replace(/^\s*\/\/.*$/gm, "");
    expect(page).toContain("A note with tags or attachments can&apos;t be locked.");
    expect(page).not.toMatch(/calendar view|on the days that matter|ChatGPT or Claude|File, Lock Note/);
  });

  it("names today's note as Pinto Notes does", () => {
    const page = postSource(JOURNAL).replace(/^\s*\/\/.*$/gm, "");
    expect(page).toContain("Open Settings, Today&apos;s note, and choose that note as the Template.");
    expect(page).toContain("tap the calendar button next to New Note");
    expect(page).toContain("press Command-T");
    expect(page).toContain("a folder named Daily");
  });
});

describe("blog pages", () => {
  const all = newestFirst();

  it("puts the newest post first, and every post on exactly one page", () => {
    const dates = all.map((p) => p.date);
    expect(dates).toEqual([...dates].sort().reverse());
    expect(pageOf(all, 1)[0].date).toBe(dates[0]);
    const shown = Array.from({ length: pageCount(all) }, (_, i) => pageOf(all, i + 1)).flat().map((p) => p.slug);
    expect(shown.sort()).toEqual(published().map((p) => p.slug).sort());
  });

  it("fills every page but the last, never makes an empty one, and folds a stray post or two into the page before", () => {
    // Page 1 has one more: its newest post is a wide card above a full grid (FIRST_PAGE). A last page
    // of FOLD posts or fewer joins the one before it.
    const n = pageCount(all);
    expect(pageOf(all, 1).length).toBeGreaterThanOrEqual(Math.min(FIRST_PAGE, all.length));
    for (let i = 2; i < n; i++) expect(pageOf(all, i)).toHaveLength(PER_PAGE);
    if (n > 1) expect(pageOf(all, n).length).toBeGreaterThan(FOLD);
    expect(pageOf(all, n + 1)).toHaveLength(0);
    expect(pageCount([])).toBe(1);
    const fake = (k: number) => all.slice(0, 1).flatMap(() => Array.from({ length: k }, () => all[0]));
    expect(pageCount(fake(FIRST_PAGE + FOLD))).toBe(1);
    expect(pageOf(fake(FIRST_PAGE + FOLD), 1)).toHaveLength(FIRST_PAGE + FOLD);
    expect(pageCount(fake(FIRST_PAGE + FOLD + 1))).toBe(2);
    expect(pageCount(fake(FIRST_PAGE + PER_PAGE + 1))).toBe(2);
    for (const c of categories()) {
      const list = all.filter((p) => p.category === c);
      for (let i = 2; i <= pageCount(list); i++) expect(pageOf(list, i).length, c).toBeGreaterThan(FOLD);
    }
  });

  it("sends a page number past a list's last page to its last page (308), never a 404", async () => {
    const redirects = await nextConfig.redirects!();
    const apple = categoryPath("Apple Notes");
    const appleLast = pageCount(all.filter((p) => p.category === "Apple Notes"));
    expect(redirects).toContainEqual({ source: `${apple}/page/${appleLast + 1}`, destination: pagePath(apple, appleLast), permanent: true });
    const last = pageCount(all);
    expect(redirects).toContainEqual({ source: `/blog/page/${last + 1}`, destination: pagePath("/blog", last), permanent: true });
    // Never a live page.
    for (let n = 2; n <= last; n++) expect(redirects.some((r) => r.source === `/blog/page/${n}`)).toBe(false);
  });

  it("shows every published post on the index: featured as a card, or once under More answers", () => {
    const live = published().map((p) => p.slug);
    for (const f of FEATURED) expect(live, f).toContain(f);
    const asked = SHELVES.flatMap((sh) => sh.items.map((i) => i.slug));
    expect(new Set(asked).size).toBe(asked.length);
    for (const slug of live) expect(FEATURED.includes(slug) || asked.includes(slug), slug).toBe(true);
  });

  it("keeps page 1 at the list's own address", () => {
    expect(pagePath("/blog", 1)).toBe("/blog");
    expect(pagePath("/blog", 2)).toBe("/blog/page/2");
    expect(pagePath("/blog/category/guides", 3)).toBe("/blog/category/guides/page/3");
  });

  it("builds a static page for every page after the first, and a page for every category", async () => {
    const index = await import("../app/blog/page/[n]/page");
    expect(index.generateStaticParams()).toEqual(Array.from({ length: pageCount(all) - 1 }, (_, i) => ({ n: String(i + 2) })));
    const cat = await import("../app/blog/category/[category]/page");
    expect(cat.generateStaticParams()).toEqual(categories().map((c) => ({ category: categoryAnchor(c) })));
  });

  it("lists every page of the index and of each category in the sitemap, and never /page/1", () => {
    const urls = sitemap().map((e) => e.url.replace("https://pintonotes.com", ""));
    for (let i = 1; i <= pageCount(all); i++) expect(urls).toContain(pagePath("/blog", i));
    for (const c of categories()) expect(urls).toContain(categoryPath(c));
    expect(urls.some((u) => u.endsWith("/page/1"))).toBe(false);
    expect(new Set(urls).size).toBe(urls.length);
  });

  it("redirects /page/1 to the list's own address", async () => {
    const redirects = await nextConfig.redirects!();
    expect(redirects).toContainEqual({ source: "/blog/page/1", destination: "/blog", permanent: true });
  });

  it("redirects a guessed post address that 404ed to the real post", async () => {
    const redirects = await nextConfig.redirects!();
    expect(redirects).toContainEqual({ source: "/blog/obsidian-mcp-servers-compared", destination: "/blog/obsidian-mcp", permanent: true });
  });
});

describe("the rename from Amber Notes", () => {
  it("keeps the comparison's old address working, straight to the Apple Notes page, and links only to that", async () => {
    const redirects = await nextConfig.redirects!();
    expect(redirects).toContainEqual({ source: "/blog/amber-notes-vs-apple-notes", destination: "/", permanent: true });
    for (const p of posts) expect(postSource(p.slug), p.slug).not.toContain("/blog/amber-notes-vs-apple-notes");
  });

  it("has a page for the old name that search may index, listed in the sitemap and /llms.txt", async () => {
    const page = await import("../app/amber-notes/page");
    expect(page.metadata.title).toBe("Amber Notes is now Pinto Notes");
    expect(page.metadata.alternates?.canonical).toBe("/amber-notes");
    expect(page.metadata.robots).toEqual({ index: true, follow: true });
    const description = String(page.metadata.description);
    expect(description.length).toBeGreaterThanOrEqual(70);
    expect(description.length).toBeLessThanOrEqual(160);
    expect(sitemap().map((e) => e.url)).toContain("https://pintonotes.com/amber-notes");
    expect(llmsTxt()).toContain("https://pintonotes.com/amber-notes");
    // The catch-all noindex header leaves this page out, and only this page.
    const noindex = (await nextConfig.headers!()).find((h) => h.headers.some((x) => x.key === "X-Robots-Tag" && h.source.startsWith("/((?!")))!;
    const re = new RegExp(`^${noindex.source}$`);
    expect(re.test("/amber-notes")).toBe(false);
    expect(re.test("/amber-notes/x")).toBe(true);
    expect(re.test("/n/abc")).toBe(true);
  });
});

describe("the site's own images", () => {
  it("may be indexed, so Google shows the favicon and the hero as the thumbnail; shared notes stay private", async () => {
    const noindex = (await nextConfig.headers!()).find((h) => h.headers.some((x) => x.key === "X-Robots-Tag" && h.source.startsWith("/((?!")))!;
    const re = new RegExp(`^${noindex.source}$`);
    for (const path of ["/favicon.ico", "/icon.png", "/icon-48.png", "/icon-96.png", "/apple-icon.png", "/mark.png", "/opengraph-image", "/search-thumbnail.jpg", "/home-v5/hero/phone-shoulder.webp", "/demo/lisbon/lisbon-1-faded.webp", "/art/x.webp", "/apple-notes.webp", "/hero-groceries.jpg", "/icon-192.png"]) {
      expect(re.test(path), path).toBe(false);
    }
    // Next reads `source` with path-to-regexp, which refuses capturing groups: the build fails, not this test, without this line.
    // eslint-disable-next-line @typescript-eslint/no-require-imports
    const { pathToRegexp } = require("next/dist/compiled/path-to-regexp");
    expect(() => pathToRegexp(noindex.source)).not.toThrow();
    for (const path of ["/n/abc", "/n/abc/photo.png", "/s/abc/a.jpg", "/t/abc/a.webp", "/report/abc", "/report/abc/shot.png", "/api/x.png", "/iconic", "/favicon.ico/x"]) {
      expect(re.test(path), path).toBe(true);
    }
  });
});

describe("the blog's feed", () => {
  it("lists every published post, newest first, at its address on pintonotes.com", () => {
    const xml = feedXml();
    const links = [...xml.matchAll(/<item>[\s\S]*?<link>([^<]+)<\/link>/g)].map((m) => m[1]);
    expect(links).toEqual(newestFirst().map((p) => `https://pintonotes.com/blog/${p.slug}`));
    for (const p of posts.filter((x) => x.draft)) expect(xml).not.toContain(`/blog/${p.slug}<`);
    expect(xml).toContain('<atom:link href="https://pintonotes.com/blog/feed.xml" rel="self" type="application/rss+xml" />');
    expect(xml).not.toContain("ambernotes.app");
  });

  it("escapes titles and descriptions, so the feed stays well-formed", () => {
    const xml = feedXml();
    expect(xml.replace(/&(?:amp|lt|gt|quot);/g, "")).not.toContain("&");
    for (const body of xml.matchAll(/<(?:title|description)>([^<]*)<\/(?:title|description)>/g)) expect(body[1]).not.toMatch(/[<>]/);
  });

  it("is named on every page, so feed readers find it", () => {
    const m = pageMetadata({ title: "x", description: "y", path: "/z" });
    expect(m.alternates?.types).toEqual({ "application/rss+xml": [{ url: "/blog/feed.xml", title: "Pinto Notes blog" }] });
  });
});

describe("share images", () => {
  it("gives every published post its own share card, and every other page the site's", async () => {
    const { postMetadata } = await import("./PostPage");
    const route = await import("../app/og/blog/[slug]/route");
    expect(route.generateStaticParams()).toEqual(published().map((p) => ({ slug: p.slug })));
    for (const p of posts) {
      const m = postMetadata(p.slug);
      const og = (m.openGraph as { images: { url: string }[] }).images[0].url;
      const tw = (m.twitter as { images: { url: string }[] }).images[0].url;
      expect(og, p.slug).toBe(p.draft ? DEFAULT_SHARE_IMAGE.url : `/og/blog/${p.slug}`);
      expect(tw, p.slug).toBe(og);
    }
    // Pages with a card of their own keep it.
    for (const page of ["help", "download"]) {
      const src = readFileSync(new URL(`../app/${page}/page.tsx`, import.meta.url), "utf8");
      expect(src, page).toContain(`url: "/${page}/opengraph-image"`);
    }
    const index = pageMetadata({ title: "x", description: "y", path: "/z" });
    expect((index.openGraph as { images: { url: string }[] }).images[0].url).toBe(DEFAULT_SHARE_IMAGE.url);
  });

  it("has a JPEG copy of every published post's cover for its share card", () => {
    for (const p of published()) {
      const name = p.thumb.src.replace(/^\/blog\//, "").replace(/\.webp$/, "");
      expect(existsSync(new URL(`./og/covers/${name}.jpg`, import.meta.url)), name).toBe(true);
    }
  });
});

/// Comparison posts that name other apps' iPad apps (which people search for), checked sentence by sentence instead.
const COMPARES_IPAD_APPS = ["best-notes-app-for-mac", "best-ai-notes-app"];

describe("site copy", () => {
  // Plain writing rules for the blog: no em dashes, and no device the app doesn't run on.
  const texts = [llmsFullTxt(), ...posts.map((p) => postSource(p.slug)), JSON.stringify(posts)];
  it("uses no em dashes", () => { for (const t of texts) expect(t).not.toContain("—"); });
  it("names only the devices the app runs on", () => {
    for (const [i, t] of texts.entries()) {
      // A comparison post may say which other apps run on iPad, but never put Pinto Notes on one.
      if (COMPARES_IPAD_APPS.includes(posts[i - 1]?.slug)) for (const s of t.split(/(?<=[.!?])\s|\n/)) expect(s).not.toMatch(/Pinto Notes[^.]*ipad|ipad[^.]*Pinto Notes/i);
      else expect(t).not.toMatch(/ipad/i);
    }
  });
});

describe("the posts removed on 14 October 2026", () => {
  // Every source file of the site, apart from the list of removed posts and the redirects that read it.
  const sources = (dir: URL): string[] =>
    readdirSync(dir, { withFileTypes: true }).flatMap((d) => {
      const url = new URL(d.isDirectory() ? `${d.name}/` : d.name, dir);
      return d.isDirectory() ? sources(url) : /\.(tsx?|md|txt|json|xml)$/.test(d.name) ? [url.pathname] : [];
    });
  const removed = Object.keys(REMOVED_POSTS);

  it("answers each removed address with a 308 straight to the page that replaced it", async () => {
    const compiled = "next/dist/compiled/path-to-regexp";
    const { pathToRegexp } = (await import(compiled)) as { pathToRegexp: (source: string, keys: unknown[]) => RegExp };
    const redirects = await nextConfig.redirects!();
    const target = (path: string) => redirects.find((r) => pathToRegexp(r.source, []).test(path));
    for (const [slug, destination] of Object.entries(REMOVED_POSTS)) {
      const r = target(`/blog/${slug}`);
      // permanent: true is how Next.js answers 308.
      expect(r, slug).toEqual({ source: `/blog/${slug}`, destination, permanent: true });
      // No chains: the target is a page, not another redirect.
      expect(target(destination), destination).toBeUndefined();
    }
    expect(target("/blog/amber-notes-vs-apple-notes")?.destination).toBe("/");
  });

  it("sends each one to a page that exists", () => {
    const live = new Set([...sitemap().map((e) => new URL(e.url).pathname)]);
    for (const destination of Object.values(REMOVED_POSTS)) expect(live.has(destination), destination).toBe(true);
  });

  it("has no folder, no entry and no internal link left", () => {
    for (const slug of removed) {
      expect(posts.some((p) => p.slug === slug), slug).toBe(false);
      expect(existsSync(new URL(`../app/blog/${slug}`, import.meta.url)), slug).toBe(false);
    }
    const files = [...sources(new URL("../app/", import.meta.url)), ...sources(new URL("./", import.meta.url))].filter(
      (f) => !f.endsWith("/lib/removed-posts.ts") && !f.endsWith("/lib/seo.test.ts"),
    );
    const linked = new RegExp(`/blog/(${removed.join("|")})(?![\\w-])`);
    for (const f of files) expect(readFileSync(f, "utf8").match(linked)?.[0], f).toBeUndefined();
    expect(llmsTxt() + llmsFullTxt() + feedXml()).not.toMatch(linked);
  });
});

// Emil, 17 October 2026: the iPhone app isn't out, so no post may say Pinto Notes is on the iPhone today.
// Sentences about Apple Notes on iPhone are fine; these phrasings are the ones that described Pinto Notes.
describe("posts don't claim the iPhone app before it's on the App Store", () => {
  it.skipIf(APP_STORE_LIVE)("no post calls Pinto Notes an iPhone app or asks you to approve on an iPhone", () => {
    const claims = [/notes app for iPhone and Mac/, /Pinto Notes on (your|their) iPhone/, /(approve|Allow|allow)[^."]{0,60}on your iPhone or Mac/, /Pinto Notes \(iPhone and Mac\)/];
    const found = published().flatMap((p) => claims.filter((re) => re.test(postSource(p.slug))).map((re) => `${p.slug}: ${re}`));
    expect(found).toEqual([]);
  });
});
