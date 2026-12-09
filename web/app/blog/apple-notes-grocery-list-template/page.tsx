import { PostCta } from "@/lib/PostCta";
import { PostPage, postMetadata } from "@/lib/PostPage";
import { Keep, MenuPath, MenuPaths, PasteSteps, Steps } from "@/lib/PostParts";
import { SideBySide } from "@/lib/SideBySide";

export const dynamic = "force-static";
export const metadata = postMetadata("apple-notes-grocery-list-template", { title: "Apple Notes grocery list template, sorted by aisle" });

// Written 20 November 2026 for "apple notes grocery list", removed 21 November (PR #735), restored 22 November 2026 in
// pattern E (lib/SideBySide.tsx), Emil's go. Apple Notes: blog-growth/research/apple-notes-side-by-side-more-2026-11-22
// (macOS 27.0, Edit, Paste as Markdown): a heading per aisle and the items as checklists; Bananas and Butter ticked. Sharing a
// note to edit needs an Apple Account for each person and doesn't work on a locked note (support.apple.com/102462); Reminders
// has a Groceries list type from iOS 17 (support.apple.com/105086), as the post said before.
// Pinto Notes: the grocery list template's note (content/templates/grocery-list.json) with the same items in the same aisles
// and the same two ticks, drawn by the Mac app offscreen (PaneTests/HIG/BlogSnapshots.swift, appleNotesSideBySideMore).
// 2 December 2026, experiment B54 (top-3 push for "apple notes shopping list" and "apple notes grocery list", position about
// 9.5): a question heading answered in two sentences at the top, links in from six posts, and the steps re-checked against
// Apple's pages. Checklist button, Settings > Apps > Notes > Sort Checked Items: support.apple.com/102296. Mac: Notes User
// Guide, Add lists (support.apple.com/guide/notes/apd93c815aa0: "Automatically sort checked items" in Notes settings; Format >
// More > Uncheck All). Uncheck All on iPhone as on apple-notes-checklist-template (double-tap an item, Checklist, Uncheck All).
// Pin Note: File > Pin Note on a Mac, touch and hold, Pin Note on iPhone (as on apple-notes-habit-tracker). Sharing on iPhone,
// support.apple.com/102462 (23 Sep 2026): iOS 27 Share button, Share a Link, "People you choose can edit"; the first person
// joins straight away, add more with the Collaborate button, Manage Shared Note, Add Participant; iOS 26 Share, Collaborate;
// no collaborating on a locked note. Reminders Groceries list type from iOS 17: support.apple.com/105086 (11 Dec 2025).
// Pinto line checked against content/templates/grocery-list.json (the prompt files each item under its aisle heading, even
// from one long sentence).
// 9 December 2026, experiment B65 (blog-growth research/grocery-deep-pass-2026-12-09.md): 3 entrants in 7 days, 0 card clicks
// (PostHog's read key was refused, so no 28-day funnel). The card sold sorting by aisle through your AI, and this page's own
// answer says Reminders' Groceries list sorts by category for free. The rivals (AnyList, OurGroceries, Bring!) also lead with
// adding a recipe's ingredients to the list in one tap, which neither Notes nor Reminders does. Pinto's meal plan app does it
// with no AI: dinners' ingredients make one list by aisle, less the cupboard, and Had before brings a dinner's ingredients back
// (content/templates/meal-plan.app, its tests: "builds one list from the dinners", "starts a dinner from one you've had
// before"). The card and the last answer now say that. The B54 links, question heading and shopping-list wording are unchanged.

const TEMPLATE = `# Grocery list

## Fruit and veg
- [ ] Apples
- [ ] Spinach
- [ ] Lemons
- [ ] Bananas

## Bread and dairy
- [ ] Oat milk
- [ ] Sourdough
- [ ] Eggs
- [ ] Butter

## Meat and fish
- [ ] Salmon fillets
- [ ] Minced beef

## Cupboard
- [ ] Tinned tomatoes, 2 cans
- [ ] Rice
- [ ] Coffee

## Frozen
- [ ] Peas

## Household
- [ ] Bin bags
`;

const FAQ = [
  { q: "Can Apple Notes sort a grocery list?", a: [
    "Not by aisle. Notes keeps items in the order you type them. Put a heading for each aisle and add items under the right one, and turn on sorting of checked items so what's in the basket drops to the bottom of its aisle.",
  ] },
  { q: "Notes or Reminders for groceries?", a: [
    "Reminders has a Groceries list type, from iOS 17, that sorts items into categories as you add them. Notes is better when the list sits next to a meal plan or recipes, or when you want your own aisles in your shop's order.",
  ] },
  { q: "Can my family add to the same grocery list?", a: [
    "Yes. On iPhone, tap the Share button, then Share a Link, and leave it on People you choose can edit. Add more people with the Collaborate button, then Manage Shared Note, then Add Participant. On iOS 26 it's Share, then Collaborate. Everyone needs an Apple Account, and a locked note can't be shared to edit. Ticks and new items show up for everyone.",
  ] },
  { q: "Is there a grocery list that sorts itself?", a: [
    "Pinto Notes has a free meal plan that writes the grocery list from the week's dinners, by aisle, and leaves off what's always in the cupboard. Its free grocery list template is sorted by aisle too: tell your AI what you need, even in one long sentence, and it files each item under its aisle.",
  ] },
];

export default function Page() {
  return (
    <PostPage
      slug="apple-notes-grocery-list-template"
      cover={false}
      intro={<>A grocery list to paste into Apple Notes, sorted by aisle, and how to share it with everyone at home.</>}
      answer={<>
        <h2 id="make-one">How do you make a shopping list in Apple Notes?</h2>
        <p>Make a new note with a heading for each aisle, in the order you walk the shop, and put the things you need under each one as a checklist. Tick them off as you shop, and share the note so everyone at home can add to it.</p>
        <Keep title="Grocery list for Apple Notes" text={TEMPLATE} fold={10}
          note={<PasteSteps />} />
        {/* Experiment B39: the download card back on the first screen, under the template. */}
        {/* Experiment B65: the card sells the list made from the week's dinners, with no AI. */}
        <PostCta slug="apple-notes-grocery-list-template" position="answer" title="Shopping for the week's dinners?">
          <p>Add them to Pinto Notes&apos; free meal plan and it writes the grocery list for you, by aisle, without what&apos;s always in the cupboard. Next week, pick a dinner you&apos;ve had before and its groceries come with it.</p>
        </PostCta>
        <SideBySide slug="apple-notes-grocery-list-template"
          apple={{ src: "/blog/side-by-side/grocery-list-template-apple-notes", width: 489, height: 1283, line: "Holds the list. You put each thing under its aisle.",
            alt: "The grocery list template in Apple Notes on macOS 27: six aisles as headings with a checklist under each, Bananas and Butter ticked." }}
          pinto={{ frame: false, title: "The same list in Pinto Notes", line: "Tell your AI what you need, in one sentence, and it puts each thing under its aisle.",
            alt: "The same grocery list in the Pinto Notes grocery list template: the same six aisles and items, with Bananas and Butter ticked.",
            phone: { src: "/blog/side-by-side/grocery-list-pinto-phone", width: 780, height: 1593 },
            desk: { src: "/blog/side-by-side/grocery-list-pinto-mac", width: 1520, height: 1208 },
            template: "grocery-list" }} />
      </>}
      faq={FAQ}
    >
      <h2 id="how">How to use it</h2>
      <Steps>
        <li>Put the aisles in the order you walk your shop. Keep a word in every line: an empty checklist item doesn&apos;t survive the paste.</li>
        <li>On a Mac, make a new note and paste with <MenuPath steps={["Edit", "Paste as Markdown"]} /> On iPhone, type the aisles and items, select the items and tap the Checklist button.</li>
        <li>Turn on sorting, so each thing you tick drops to the bottom of its aisle. On a Mac, select Automatically sort checked items in Notes settings. On iPhone it&apos;s Settings, Apps, Notes, Sort Checked Items.</li>
        <li>Pin the note, so the list stays at the top of your notes.
          <MenuPaths rows={[
            { on: "Mac", steps: ["File", "Pin Note"] },
            { on: "iPhone", steps: ["Touch and hold the note", "Pin Note"] },
          ]} /></li>
        <li>Share it so everyone at home can add to it. Everyone needs an Apple Account. Share a link and leave it on People you choose can edit. The first person you send it to joins straight away, and you add the rest yourself.
          <MenuPaths rows={[
            { on: "Share it", steps: ["Share", "Share a Link"] },
            { on: "Add someone", steps: ["Collaborate", "Manage Shared Note", "Add Participant"] },
          ]} />
          Those are the iPhone steps in iOS 27. On iOS 26 it&apos;s Share, then Collaborate.</li>
        <li>Untick the weekly things when you&apos;re back from the shop.
          <MenuPaths rows={[
            { on: "Mac", steps: ["Format", "More", "Uncheck All"] },
            { on: "iPhone", steps: ["Double-tap an item", "Checklist", "Uncheck All"] },
          ]} /></li>
      </Steps>
      <p>If you&apos;ve never made one, here&apos;s how to <a href="/blog/apple-notes-checklist-template">make a checklist in Notes</a> on iPhone and Mac.</p>
      <p>Going away? A <a href="/blog/apple-notes-packing-list-template">packing list in Apple Notes</a> works like this one, with a heading for each kind of thing instead of each aisle.</p>
      <p>More for Apple Notes: <a href="/blog/apple-notes-meal-planner-template">a meal planner</a>, <a href="/blog/iphone-notes-meal-plan-template">a meal plan from the dinners you cook</a>, <a href="/blog/apple-notes-recipe-template">a recipe template</a> and <a href="/blog/apple-notes-templates">five more templates</a>.</p>
    </PostPage>
  );
}
