import { PostCta } from "@/lib/PostCta";
import { PostPage, postMetadata } from "@/lib/PostPage";
import { Keep, MenuPath, MenuPaths, PasteSteps, Steps } from "@/lib/PostParts";
import { SideBySide } from "@/lib/SideBySide";

export const dynamic = "force-static";
export const metadata = postMetadata("apple-notes-journal-template", { title: "Apple Notes journal template, one entry a day" });

// Written 21 November 2026 for "apple notes journal template", removed 21 November (PR #735), restored 22 November 2026 in
// pattern E (lib/SideBySide.tsx), Emil's go. Apple Notes: blog-growth/research/apple-notes-side-by-side-more-2026-11-22
// (macOS 27.0, Edit, Paste as Markdown): title, a heading for the questions and each day, the questions numbered and each
// day's lines dashed. Locked notes open with a password, Face ID or Touch ID; search reads every word; #word makes a tag that a
// Smart Folder can use: from earlier posts tried on macOS 27, as the post said before.
// Pinto Notes: the daily journal template's note (content/templates/daily-journal.json) with the same questions and the same
// two days in the same words, drawn by the Mac app offscreen (PaneTests/HIG/BlogSnapshots.swift, appleNotesSideBySideMore).
// 5 December 2026, experiment B61 (top-3 push for "apple notes journal template", "iphone notes journal" and "journaling in
// apple notes", position about 9.5): a question heading answered in two sentences at the top, links in from six posts with
// the searched words, and every fact re-checked. Lock, iPhone: iPhone User Guide, Lock your notes (iOS 27,
// support.apple.com/guide/iphone/iphf177bb154: open the note, tap the Note Actions button, then Lock; "You can't lock notes
// with video, audio, PDF, or file attachments, notes with tags"); support.apple.com/102537 (iPhone passcode or a Notes
// password; Face ID or Touch ID). Lock, Mac: Notes User Guide, Lock your notes (macOS 27, not28c5f5468: the More button next
// to the search field, Lock Note; login password or a custom password, Touch ID; no tags or attachments). Pin: Mac, Sort and
// pin notes (apdb54e469b6: File > Pin Note); iPhone, touch and hold the note, Pin Note (iphone/ipha61270292, as on
// apple-notes-habit-tracker). Notes makes no dated note and has no calendar of notes in Apple's guides, so the page claims
// neither. The old line about tagging the days that matter is gone: a tag is on the whole note, and a tagged note can't be
// locked. Pinto: today's note (Pane/Model/DailyNotes.swift, Pane/Views/ComposeButton.swift, Pane/Views/SettingsPages.swift):
// the calendar button beside New Note (iPhone) or at the top of the sidebar, or File, Today's Note, Command-T (Mac), opens a
// note titled with the date, started from the note picked in Settings, Today's note, Template, in a folder named Daily; in
// the apps since 1.4. The AI writes the entry from the template's prompt (content/templates/daily-journal.json).

const TEMPLATE = `# Daily journal

## Questions
1. What happened today?
2. What took energy, and what gave it back?
3. What do I want to remember?
4. What's one thing for tomorrow?

## Sunday 22 November
- Today: quiet day. Finished the bookshelf and went for a long walk.
- Energy: low after lunch, better after coffee with Jonas.
- Remember: the bakery on the corner opens at seven.
- Tomorrow: call Mum.

## Saturday 21 November
- Today: helped Maja move. It went faster than we feared.
- Energy: the stairs took it, the pizza after gave it back.
- Remember: Maja said the new flat gets the evening sun.
- Tomorrow: reply to the landlord before noon.
`;

const FAQ = [
  { q: "Does Apple Notes have a journal template?", a: [
    "No. Apple Notes has no templates. One note with a few questions at the top and a heading for each day works as a journal, and you can paste the template on this page straight in.",
  ] },
  { q: "Should I use one note per day or one note for the whole journal?", a: [
    "One note is easier to keep up: it's always in the same place, and the last few days are right under the questions. When it gets long, start a new note for the next month. A note per day works too, but Notes doesn't make it for you, so you type the date as the title each time.",
  ] },
  { q: "Can I lock my journal in Apple Notes?", a: [
    "Yes. Lock the journal note itself, and every day in it is locked with it. It opens with your iPhone passcode, your Mac login password or a separate Notes password, and Face ID or Touch ID can open it too. A note with tags or attachments can't be locked.",
  ] },
  { q: "How do I find an old journal entry?", a: [
    "Search reads every word in every note, so search for a name, a place or a word you remember writing. A tag like #trip lets a Smart Folder gather the notes that have it, but a note with tags can't be locked.",
  ] },
  { q: "Is there a journal that writes the entry for me?", a: [
    "Pinto Notes has a free daily journal template with the same four questions. Tell your AI about your day, or let it ask the questions, and it writes the entry in your words, newest day first.",
  ] },
];

export default function Page() {
  return (
    <PostPage
      slug="apple-notes-journal-template"
      cover={false}
      intro={<>A daily journal template to paste into Apple Notes, how to keep it private, and how to find old days again.</>}
      answer={<>
        <h2 id="keep-one">How do you keep a journal in Apple Notes?</h2>
        <p>Keep one running note with a dated heading for each day, newest first, or make a new note each day with the date as its title. To keep it private, lock the note, and pin it so it stays at the top of your notes.</p>
        <Keep title="Daily journal for Apple Notes" text={TEMPLATE} fold={10}
          note={<PasteSteps />} />
        {/* Experiment B39: the download card back on the first screen, under the template. */}
        <PostCta slug="apple-notes-journal-template" position="answer" title="Want a journal that asks you the questions?">
          <p>Tell your AI about your day, or let it ask. Pinto Notes&apos; free daily journal gets the entry in your words, newest day first.</p>
        </PostCta>
        <SideBySide slug="apple-notes-journal-template"
          apple={{ src: "/blog/side-by-side/journal-template-apple-notes", width: 990, height: 813, line: "Holds the journal. You write each day by hand.",
            alt: "The journal template in Apple Notes on macOS 27: four questions, then Sunday 22 and Saturday 21 November with four lines each." }}
          pinto={{ frame: false, title: "The same journal in Pinto Notes", line: "Tell your AI about your day, or let it ask the questions. It writes the entry in your words.",
            alt: "The same two days in the Pinto Notes daily journal template, under the same four questions, newest day first.",
            phone: { src: "/blog/side-by-side/daily-journal-pinto-phone", width: 780, height: 1373 },
            desk: { src: "/blog/side-by-side/daily-journal-pinto-mac", width: 1520, height: 1123 },
            template: "daily-journal" }} />
      </>}
      faq={FAQ}
    >
      <h2 id="how">How to use it</h2>
      <Steps>
        <li>On a Mac, make a new note and paste with <MenuPath steps={["Edit", "Paste as Markdown"]} /> Then delete the two example days.</li>
        <li>Each evening, add the day as a heading under the questions and answer them in a line each. Newest day first.</li>
        <li>Pin the note so it stays at the top of your notes.
          <MenuPaths rows={[
            { on: "Mac", steps: ["File", "Pin Note"] },
            { on: "iPhone", steps: ["Touch and hold the note", "Pin Note"] },
          ]} /></li>
        <li>To keep it private, lock it. A note with tags or attachments can&apos;t be locked.
          <MenuPaths rows={[
            { on: "Mac", steps: ["More button", "Lock Note"] },
            { on: "iPhone", steps: ["Open the note", "Note Actions button", "Lock"] },
          ]} /></li>
        <li>When it gets long, start a new note for the next month.</li>
      </Steps>

      <h2 id="today">A dated journal page every day, in Pinto Notes</h2>
      <p>
        In Apple Notes you type the date each time you start a day. Pinto Notes has a button for it. Today&apos;s note is a new
        note titled with the date, started from a note you pick. Tap it again the same day and that note opens.
      </p>
      <Steps>
        <li>In Pinto Notes, make a new note titled Journal page, with the four questions above under the title.</li>
        <li>Open Settings, Today&apos;s note, and choose that note as the Template.</li>
        <li>Each evening, tap the calendar button next to New Note. On a Mac it&apos;s at the top of the sidebar, or press Command-T.</li>
      </Steps>
      <p>Each day&apos;s note goes in a folder named Daily, so every entry is still there to look back on.</p>
      <p>To tick habits as well as write, keep a <a href="/blog/apple-notes-habit-tracker">habit tracker in Apple Notes</a> next to your journal: one note a week, with your habits as a checklist under each day.</p>
      <p>More for Apple Notes: <a href="/blog/apple-notes-mood-tracker">a mood tracker</a>, <a href="/blog/apple-notes-bullet-journal-template">a bullet journal</a> and <a href="/blog/apple-notes-templates">five more templates</a>.</p>
    </PostPage>
  );
}
