import { PostCta } from "@/lib/PostCta";
import { PostPage, postMetadata } from "@/lib/PostPage";
import { Keep, MenuPath, MenuPaths, PasteSteps, Steps } from "@/lib/PostParts";
import { SideBySide } from "@/lib/SideBySide";

export const dynamic = "force-static";
export const metadata = postMetadata("iphone-notes-meal-plan-template", { title: "iPhone Notes meal plan template, from the dinners you cook" });

// Written 29 November 2026 for "iphone notes meal plan template" (Google autocomplete, US: also "iphone notes meal planner",
// "meal plan iphone notes", "apple notes meal plan template", "iphone notes planner template"), in pattern E (lib/SideBySide.tsx),
// experiment B50. Page 1 is Etsy Apple Notes meal plan templates, a 2020 r/LifeProTips post, App Store meal planners, a
// Pinterest pin and a long meal planning guide; pintonotes.com isn't on it, while apple-notes-meal-planner-template is #8 for
// "apple notes meal plan template". This one is the week picked from a running list of the dinners you cook (the meal idea
// Reddit likes most, research/template-posts-diagnosis-2026-11-24.md); the full week with the grocery list by aisle is
// apple-notes-meal-planner-template, and the two link to each other.
// Words: Codex, GPT-6.1 Sol, checked and edited. Research: blog-growth/research/apple-notes-meal-plan-bujo-2026-11-29.md.
// Apple Notes: macOS 27 VM, Edit, Paste as Markdown: the # line the title, the plain line text, three headings, the dinners as
// dashed lists, To buy as nine checklist items with Chicken thighs and Lemons ticked. File, Duplicate Note and Format, More,
// Uncheck All: the VM's menus. iPhone Checklist button: support.apple.com/102296. Apple's iPhone guide has no Duplicate Note,
// so the duplicate step is for the Mac only. Sharing to edit: support.apple.com/guide/iphone/share-and-collaborate-iphe4d04f674/ios.
// Pinto Notes: content/templates/meal-plan.app drawn by scripts/blog-side-by-side-apps.ts (meal-plan-rotation): the same four
// dinners on Monday 7 December 2026, the other four of the eight in the two earlier weeks, Chicken thighs and Lemons bought.
// Had before (a new dinner starts from one you've had: dish, recipe and ingredients) and Earlier weeks:
// meal-plan.app/docs/README.md, Decisions.

const TEMPLATE = `# Meal plan, week of 7 December

Pick this week's dinners from the list at the bottom. Shop from To buy.

## This week
- Monday: lemon chicken with rice
- Tuesday: pasta with tomato and basil
- Wednesday: fish tacos
- Thursday: chickpea curry

## To buy
- [ ] Chicken thighs
- [ ] Lemons
- [ ] Cherry tomatoes
- [ ] Basil
- [ ] White fish
- [ ] Limes
- [ ] Tortillas
- [ ] Chickpeas
- [ ] Coconut milk

## Dinners we cook
- Lemon chicken with rice
- Pasta with tomato and basil
- Fish tacos
- Chickpea curry
- Homemade pizza
- Roast chicken
- Salmon with greens
- Chili with beans
`;

const FAQ = [
  { q: "Where can I keep a running list of dinners in iPhone Notes?", a: [
    "At the bottom of the meal plan, under a Dinners we cook heading, one dinner a line. Add a dinner when you try a new one, and pick from the list when you write next week's plan.",
  ] },
  { q: "Will Notes fill To buy from the dinners at the top?", a: [
    "No. Notes keeps what you type, so each week you read through the dinners and write what you need under To buy.",
  ] },
  { q: "What should I change in the meal note when a new week starts?", a: [
    "Change the week and the dinners, then untick To buy and edit the shopping items. On iPhone, double-tap an item, then Checklist, Uncheck All. On a Mac, Format, More, Uncheck All. To keep the old week, duplicate the note first on a Mac with File, Duplicate Note.",
  ] },
  { q: "What does a second person need to edit the dinner note?", a: [
    "Both of you need an Apple Account. Share the note and choose that people can make changes, so either of you can edit the dinners or the shopping list.",
  ] },
  { q: "Can ChatGPT or Claude plan a week from dinners I've had before?", a: [
    "Yes, in Pinto Notes' free meal plan. Ask your AI to plan the week from the dinners you've had, and it fills in the days. The grocery list builds itself from their ingredients.",
  ] },
];

export default function Page() {
  return (
    <PostPage
      slug="iphone-notes-meal-plan-template"
      cover={false}
      intro={<>This week&apos;s dinners, picked from a running list of the dinners you cook, with the shopping list in the same iPhone Notes note.</>}
      answer={<>
        <Keep title="Meal plan for iPhone Notes" text={TEMPLATE} fold={10}
          note={<PasteSteps />} />
        {/* Experiment B50: the download card on the first screen, under the template, as on every template post (B39). */}
        <PostCta slug="iphone-notes-meal-plan-template" position="answer" title="Writing the same shopping list again each week?">
          <p>In Pinto Notes&apos; free meal plan, pick a dinner you&apos;ve had before and its groceries come with it. The shopping list builds itself by aisle.</p>
        </PostCta>
        <SideBySide slug="iphone-notes-meal-plan-template"
          apple={{ src: "/blog/side-by-side/meal-plan-template-apple-notes", width: 991, height: 1272, line: "Keeps your dinners and the shopping list together. You write the list from the dinners yourself each week.",
            alt: "The meal plan in Apple Notes on macOS 27: four dinners for the week of 7 December, nine things under To buy with Chicken thighs and Lemons ticked, and eight dinners under Dinners we cook." }}
          pinto={{ title: "The same meal plan in Pinto Notes", line: "Pick a dinner you've had before and its ingredients come with it, so its groceries land on the list.",
            alt: "The same four dinners in the Pinto Notes meal plan on Monday 7 December: 7 to buy, 2 of 9 bought, and the two earlier weeks' dinners under Earlier weeks. On iPhone, Friday's dinner sheet is open, and Had before offers Homemade pizza, Salmon with greens, Chili with beans and Roast chicken.",
            phone: { src: "/blog/side-by-side/meal-plan-rotation-pinto-phone", width: 780, height: 1144 },
            desk: { src: "/blog/side-by-side/meal-plan-rotation-pinto-mac", width: 1526, height: 2100 },
            template: "meal-plan" }} />
      </>}
      faq={FAQ}
    >
      <h2 id="how">How to use it</h2>
      <Steps>
        <li>Change the dinners and the shopping to yours. Keep a word in every line: an empty checklist item doesn&apos;t survive the paste.</li>
        <li>On iPhone, type the lines, select the shopping items and tap the Checklist button. On a Mac, make a new note and paste with <MenuPath steps={["Edit", "Paste as Markdown"]} /></li>
        <li>Each week, pick dinners from the list at the bottom and write them under This week, then write what you need under To buy. When you try a new dinner, add it to the list.</li>
        <li>In the shop, tick things as you buy them. Next week, untick To buy before you change it.
          <MenuPaths rows={[
            { on: "iPhone", steps: ["Double-tap an item", "Checklist", "Uncheck All"] },
            { on: "Mac", steps: ["Format", "More", "Uncheck All"] },
          ]} /></li>
      </Steps>
      <p>For a bigger shop, the <a href="/blog/apple-notes-grocery-list-template">grocery list in Apple Notes</a> puts a heading over each aisle, so you walk the shop once.</p>
      <p>More for Apple Notes: <a href="/blog/apple-notes-meal-planner-template">a full week with the grocery list by aisle</a> and <a href="/blog/apple-notes-recipe-template">a recipe template</a>.</p>
    </PostPage>
  );
}
