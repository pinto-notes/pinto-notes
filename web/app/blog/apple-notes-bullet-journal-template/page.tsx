import { PostCta } from "@/lib/PostCta";
import { PostPage, postMetadata } from "@/lib/PostPage";
import { Keep, MenuPath, PasteSteps, Steps } from "@/lib/PostParts";
import { SideBySide } from "@/lib/SideBySide";

export const dynamic = "force-static";
export const metadata = postMetadata("apple-notes-bullet-journal-template", { title: "Apple Notes bullet journal template with a mood tracker" });

// Written 29 November 2026 for "apple notes bullet journal template" (Google autocomplete, US: also "apple notes bullet journal",
// "using apple notes as bullet journal", "bullet journal iphone notes"), in pattern E (lib/SideBySide.tsx), experiment B50.
// Page 1 is an AI Overview with a daily template, a 2021 Hello Brio post, a tablet bullet journal guide, a year-old r/bujo
// thread, Etsy journal templates, Forever Notes and a bullet journal app; pintonotes.com isn't on it. One note a month: a key,
// the monthly log, today's log and a mood tracker. A written entry a day is apple-notes-journal-template; mood with energy and
// sleep is apple-notes-mood-tracker. Both link here.
// Words: Codex, GPT-6.1 Sol, checked and edited. Research: blog-growth/research/apple-notes-meal-plan-bujo-2026-11-29.md.
// Apple Notes: macOS 27 VM, Edit, Paste as Markdown: the # line the title, the key line text, three headings, the ○, • and →
// lines as dashed list items, Post the cards ticked. File, Duplicate Note: the VM's menu. iPhone Checklist button:
// support.apple.com/102296. On iPhone a web page's text pastes as plain text (B39), so the iPhone step turns the task lines
// into a checklist by hand. No advice on mood or mental health.
// Pinto Notes: content/templates/mood-energy-log.app drawn by scripts/blog-side-by-side-apps.ts (bullet-journal-mood): the
// same ten days (good 4, okay 3, low 2, great 5) on Thursday 10 December 2026, the Month tab, cut under the calendar. Month
// colours the calendar by mood and shows the average; your AI logs a day and answers from the days:
// mood-energy-log.app/docs/README.md.

const TEMPLATE = `# December bullet journal

Key: a checkbox is a task, ○ an event, • a note, → moved to another day.

## Monthly log
- 4 Fri: office party
- 12 Sat: Maja's birthday
- 24 Thu: Christmas Eve at Mom's

## Thursday 10 December
- [ ] Post the cards
- [ ] Wrap Maja's present
- ○ Dinner with Sam at 7
- • Maja would like a plant
- → Book the dentist, moved to Monday

## Mood tracker
- 1 Tue: good
- 2 Wed: okay
- 3 Thu: good
- 4 Fri: low
- 5 Sat: great
- 6 Sun: good
- 7 Mon: okay
- 8 Tue: okay
- 9 Wed: good
- 10 Thu: good
`;

const FAQ = [
  { q: "Can a monthly bullet journal work in Apple Notes?", a: [
    "Yes. Use checklists for tasks and lists for everything else, one note a month. Notes has no bullet journal symbols built in, so type ○ for an event, • for a note and → for a moved task.",
  ] },
  { q: "How do unfinished tasks get into the next day's log?", a: [
    "By hand. Type each task again under the next day, and turn its old line into a → line that says where it went.",
  ] },
  { q: "Should a bullet journal be one note a day or one a month?", a: [
    "Either works. One note a month keeps the monthly log and the mood tracker together as you add each day. A note a day keeps each day short.",
  ] },
  { q: "Do the mood words fill a colored calendar automatically?", a: [
    "No, they stay a list. Notes doesn't color the month, average your mood or show which days went best.",
  ] },
  { q: "Can ChatGPT or Claude log my mood and tell me how the month went?", a: [
    "Yes, in Pinto Notes' free mood and energy log. Tell your AI how your day was and it logs the mood. Ask how the month went and it answers from the days you logged.",
  ] },
];

export default function Page() {
  return (
    <PostPage
      slug="apple-notes-bullet-journal-template"
      cover={false}
      intro={<>A bullet journal for the month in one Apple Notes note, with a key, the monthly log, today&apos;s log and a mood tracker.</>}
      answer={<>
        <Keep title="Monthly bullet journal for Apple Notes" text={TEMPLATE} fold={10}
          note={<PasteSteps />} />
        {/* Experiment B50: the download card on the first screen, under the template, as on every template post (B39). */}
        <PostCta slug="apple-notes-bullet-journal-template" position="answer" title="Filling in mood words but never seeing the whole month?">
          <p>Pinto Notes&apos; free mood log colors the month by mood as you log each evening, in a few taps. It also shows your average.</p>
        </PostCta>
        <SideBySide slug="apple-notes-bullet-journal-template"
          apple={{ src: "/blog/side-by-side/bullet-journal-template-apple-notes", width: 1030, height: 1105, line: "Keeps tasks and mood words in one note. You move tasks by hand, and the moods stay a list.",
            alt: "The December bullet journal in Apple Notes on macOS 27: a key, three events in the monthly log, Thursday 10 December with Post the cards ticked, an event, a note and a moved task, and the mood tracker with a word for each day from 1 Tue to 10 Thu." }}
          pinto={{ title: "The same mood tracker in Pinto Notes", line: "The same ten days on a calendar, each day colored by mood.",
            alt: "The Month tab of the Pinto Notes mood and energy log on Thursday 10 December 2026: December as a calendar with the same ten days colored by mood, pale for low to full color for great, and today ringed.",
            phone: { src: "/blog/side-by-side/bullet-journal-mood-pinto-phone", width: 780, height: 1080 },
            desk: { src: "/blog/side-by-side/bullet-journal-mood-pinto-mac", width: 1526, height: 1136 },
            template: "mood-energy-log" }} />
      </>}
      faq={FAQ}
    >
      <h2 id="how">How to use it</h2>
      <Steps>
        <li>Change the month, the events and the tasks to yours. Keep a word in every line: an empty checklist item doesn&apos;t survive the paste.</li>
        <li>On iPhone, paste it and delete the #, - and - [ ] marks at the start of the lines. Then select the task lines and tap the Checklist button. On a Mac, make a new note and paste with <MenuPath steps={["Edit", "Paste as Markdown"]} /></li>
        <li>Each day, add a heading with the date under the last day. Tick tasks as you do them, write unfinished ones under the next day and leave a → line where they were. Each evening, add a word to the mood tracker.</li>
        <li>At the end of the month, start a new note for the next one. On iPhone, make a new note and copy the key across. On a Mac, duplicate this one, then delete the old days: <MenuPath steps={["File", "Duplicate Note"]} /></li>
      </Steps>
      <p>To tick habits every day, keep a <a href="/blog/apple-notes-habit-tracker">habit tracker in Apple Notes</a> beside it: one note a week, with a heading for each day.</p>
      <p>To write a few lines about each day instead of tasks, keep an <a href="/blog/apple-notes-journal-template">Apple Notes journal</a> as well: four short questions and one entry a day.</p>
      <p>More for Apple Notes: <a href="/blog/apple-notes-mood-tracker">a mood tracker with energy and sleep</a> and <a href="/blog/apple-notes-daily-planner-template">a daily planner</a>.</p>
    </PostPage>
  );
}
