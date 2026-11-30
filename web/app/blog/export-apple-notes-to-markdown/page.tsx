import { PostPage, postMetadata } from "@/lib/PostPage";
import { PostCta } from "@/lib/PostCta";
import { Answer, MenuPaths, PostFigure } from "@/lib/PostParts";

export const dynamic = "force-static";
export const metadata = postMetadata("export-apple-notes-to-markdown");

const FAQ = [
  { q: "Can Apple Notes export to Markdown?", a: [
    "Yes, since macOS 26 and iOS 26. On a Mac, click the note and choose File, Export as, Markdown (in macOS 27 the menu is called Export To). On iPhone, open the note, tap the Share button and tap Export as Markdown. Older versions can't export Markdown on their own.",
  ] },
  { q: "Can I export all my Apple Notes to Markdown at once?", a: [
    "Not with a documented Apple feature. On a Mac, use Exporter from the Mac App Store, Apple Notes Exporter on GitHub, or Pinto Notes. In Pinto Notes, choose File, Import Notes, Import from Apple Notes, then File, Export All Notes to save a zip of Markdown files.",
  ] },
  { q: "Does the Markdown export keep images and attachments?", a: [
    "Pictures, yes: in a test on macOS 27 they were copied into an Attachments folder next to the Markdown file and linked from the text. Links to other notes and web links were dropped, and a table cell with two lines broke its row.",
  ] },
  { q: "Can I export a locked note?", a: [
    "Unlock it first. Apple's iPhone guide says a locked note must be unlocked before you export it to Pages, and it doesn't describe a way around that for Markdown.",
  ] },
  { q: "How do I get Markdown back into Apple Notes?", a: [
    "On a Mac, choose File, Import Markdown, pick one or more files and click Import. In macOS 27 you can also pick a whole folder and keep its folder structure; the new notes land in a folder called Imported Notes.",
  ] },
];

// The whole-library route in Pinto Notes, as the Mac app's own menus name it (Pane/Views/RootView.swift: File, Import from
// Apple Notes…; File, Export All Notes…, "signed in or not"; Pane/Model/NoteExport.swift makes the zip).
const EXPORT_ALL_STEPS = [
  "Download Pinto Notes for your Mac, free.",
  "Choose File, Import Notes, Import from Apple Notes, then import your notes.",
  "Choose File, Export All Notes for a zip of Markdown files.",
];
const EXPORT_ALL_MAC = {
  fine: "Free, for macOS 26 or later. No account needed. Apple Notes isn't changed. Checklists keep their ticks with Full Disk Access. Locked notes stay in Apple Notes.",
  ios: "The import from Apple Notes runs on a Mac. Send yourself the link. The iPhone app keeps notes as Markdown too.",
};

export default function Page() {
  return (
    <PostPage
      slug="export-apple-notes-to-markdown"
      intro={<>Apple Notes can finally export Markdown on its own, which is good news if you want your notes in Obsidian, in a git repository or in a chat with your AI. Here&apos;s how it works on a Mac and an iPhone, what to check in the file, and what to use when you want every note, not just one.</>}
      answer={
        <Answer jump={[
          { href: "#mac", label: "On a Mac" },
          { href: "#iphone", label: "On iPhone" },
          { href: "#check", label: "What to check" },
          { href: "#all", label: "Every note at once" },
        ]}>
          <p>
            On macOS 26 and iOS 26 or later, Apple Notes exports a note as a Markdown file: File, Export To, Markdown on a Mac (Export as
            in macOS 26), and Share, Export as Markdown on iPhone. Apple&apos;s guides cover the note you have open. For every note at once you
            need a tool: the card below is one way, and the <a href="#all">table further down</a> lists others.
          </p>
          {/* Experiment B51 (30 Nov 2026): readers search for every note at once, so the card gives that, as Pinto's import then
              Export All Notes. It replaced B1's "Every note as Markdown, without exporting." Read by position "export-all". */}
          <PostCta slug="export-apple-notes-to-markdown" position="export-all" look="note" title="Every note as Markdown files, in their folders."
            steps={EXPORT_ALL_STEPS} macJob={EXPORT_ALL_MAC}>{null}</PostCta>
        </Answer>
      }
      hero={<PostFigure priority src="/blog/macos27/notes27-export-to" width={1138} height={855} maxWidth={569}
        alt="The File menu of Apple Notes on macOS 27 with Export To open, offering PDF and Markdown. Markdown is highlighted. Behind the menu, a Day hike packing list note."
        caption="File, Export To, Markdown, in Apple Notes on macOS 27." />}
      faq={FAQ}
    >
      <h2 id="mac">Export a note on a Mac</h2>
      <MenuPaths rows={[
        { on: "macOS 27", steps: ["File", "Export To", "Markdown"] },
        { on: "macOS 26", steps: ["File", "Export as", "Markdown"] },
      ]} />
      <ol>
        <li>Open Notes and click the note you want to export.</li>
        <li>Choose File, Export as, Markdown. In macOS 27, the menu is File, Export To, then Markdown.</li>
        <li>Type a name for the file if you want another one, and pick where to save it.</li>
        <li>Click Save.</li>
      </ol>
      <PostFigure src="/blog/macos27/notes27-copy-as-markdown" width={1400} height={836} maxWidth={600}
        alt="The Edit menu of Apple Notes on macOS 27 with Copy as Markdown highlighted, over a Spring garden plan note with its Seeds to order list selected."
        caption="Copy as Markdown copies only the part you select. New in macOS 27." />
      <p>
        To copy only part of a note, macOS 27 and iOS 27 add Copy as Markdown: select the text, then choose Edit, Copy as Markdown on a Mac,
        or Copy as Markdown in the edit menu on iPhone. It works the other way too: paste Markdown into a note and it turns into headings and
        lists. That&apos;s also the quickest way to start a note from one of these <a href="/blog/apple-notes-templates">Apple Notes templates</a>. The Mac steps come from Apple&apos;s guide, <a href="https://support.apple.com/guide/notes/import-export-and-print-notes-not201900c07/mac" rel="noopener">Import, export, and print notes on Mac</a>.
      </p>

      <h2 id="iphone">Export a note on iPhone</h2>
      <PostFigure src="/blog/drawn/iphone-md" width={1200} height={750} maxWidth={560}
        alt="A drawn iPhone with a notes icon on its screen and an arrow to the Markdown mark."
        caption="On iPhone, Share, then Export as Markdown." />
      <ol>
        <li>Open the note in Notes.</li>
        <li>Tap the Share button, then tap Export as Markdown. If you don&apos;t see it, tap the View More button first.</li>
        <li>Choose where the file goes: Save to Files, AirDrop, Mail or another app.</li>
      </ol>
      <p>
        Apple describes this in <a href="https://support.apple.com/guide/iphone/export-or-print-notes-iphdf551cfa2/ios" rel="noopener">Export or print notes on iPhone</a>.
      </p>

      <h2 id="check">What survives the export</h2>
      <p>
        Apple doesn&apos;t list what comes across, so it was tested on macOS 27 with one note that has everything: a checklist, a table with
        a two-line cell, a tag, a link to another note and a picture.
      </p>
      <PostFigure src="/blog/macos27/notes27-smart-folder-open-todos" width={2000} height={900} maxWidth={700}
        alt="The test note in Apple Notes on macOS 27: a Plan for Saturday heading, a bulleted list, a checklist with Book the ferry ticked and Pack snacks open, the tag #weekend, a table with Item, Who and Cost where one cell reads Leo and And Sam on two lines, See also Groceries as a link to another note, and a picture."
        caption="The test note in Notes on macOS 27." />
      <PostFigure src="/blog/macos27/notes27-export-markdown-textedit" width={1800} height={500} maxWidth={700}
        alt="The exported Markdown in TextEdit: - [x] Book the ferry, - [ ] Pack snacks, #weekend, a pipe table whose second row is broken across two lines at Leo / And Sam, the plain text See also Groceries, and an image link to a file in an Attachments folder."
        caption="The same note as Markdown. The ticks survive; the two-line cell breaks the table, and the link to Groceries is gone." />
      <div className="tableWrap">
        <table>
          <thead>
            <tr><th scope="col">In your note</th><th scope="col">In the Markdown file</th></tr>
          </thead>
          <tbody>
            <tr><th scope="row">Title, headings</th><td>Kept: <code>#</code>, <code>##</code> and <code>###</code></td></tr>
            <tr><th scope="row">Bold, lists</th><td>Kept: <code>**bold**</code>, <code>*</code> bullets, <code>1.</code> numbered lists</td></tr>
            <tr><th scope="row">Checklists</th><td>Kept, ticks included: <code>- [x]</code> and <code>- [ ]</code></td></tr>
            <tr><th scope="row">Tables</th><td>A pipe table with a header row. A cell with two lines breaks the row, so fix those by hand</td></tr>
            <tr><th scope="row">Pictures</th><td>Copied into an Attachments folder next to the file, and linked from the text</td></tr>
            <tr><th scope="row">Tags</th><td>Kept as plain text, like <code>#weekend</code></td></tr>
            <tr><th scope="row">Links to other notes and web links</th><td>Dropped. Only the words are left</td></tr>
            <tr><th scope="row">Locked notes</th><td>Unlock the note before you export it</td></tr>
          </tbody>
        </table>
      </div>
      <p>
        Two more things. Export writes a folder, not a lone file: the folder takes the name you type, and the Markdown file inside keeps
        the note&apos;s title. And every line ends in two spaces, which Markdown reads as a line break. Most apps don&apos;t mind.
      </p>

      <h2 id="all">Export every note at once</h2>
      <PostFigure src="/blog/drawn/export-all" width={1200} height={750} maxWidth={560}
        alt="A drawn notes icon with lines fanning into a blue folder of Markdown files."
        caption="Every note at once needs an exporter on your Mac." />
      <p>
        Apple&apos;s guides only describe exporting the note in front of you. For a folder or a whole library, the usual route is a free
        exporter that runs on your Mac and reads the Notes app for you:
      </p>
      <div className="tableWrap">
        <table>
          <thead>
            <tr><th scope="col"></th><th scope="col">What it does</th><th scope="col">Good to know</th></tr>
          </thead>
          <tbody>
            <tr><th scope="row">Apple Notes&apos; own export</th><td>One note to one Markdown file, on Mac and iPhone</td><td>macOS 26 or iOS 26 and later; nothing to install</td></tr>
            <tr><th scope="row"><a href="https://apps.apple.com/us/app/exporter/id1099120373?mt=12" rel="noopener">Exporter</a></th><td>Exports every note as Markdown or HTML. Keeps folders, dates, attachments and checklist ticks</td><td>Free Mac App Store app. The notebook filter and scheduled backups cost extra</td></tr>
            <tr><th scope="row"><a href="https://github.com/kzaremski/apple-notes-exporter" rel="noopener">Apple Notes Exporter</a></th><td>A Mac app that exports every note, in its folders, to Markdown and other formats, with attachments beside each note</td><td>Free and open source (GPL); download from GitHub; asks for Full Disk Access</td></tr>
            <tr><th scope="row"><a href="https://github.com/storizzi/notes-exporter" rel="noopener">notes-exporter</a></th><td>A command-line script that exports your notes to HTML, Markdown, PDF or Word, with images</td><td>Free and open source (MIT); needs Python and the Terminal</td></tr>
            <tr><th scope="row"><a href="/blog/import-your-notes">Pinto Notes</a></th><td>Imports Apple Notes, then exports a zip of Markdown files in their folders, with pictures, dates and tags</td><td>Free, on macOS 26 or later. Checklist ticks need Full Disk Access. Skips locked notes and attachments besides pictures</td></tr>
          </tbody>
        </table>
      </div>
      <p>
        Whichever you use, it&apos;s a copy. Apple Notes stays as it was, and a note you change tomorrow won&apos;t change in the file.
      </p>


      <h2>If you&apos;re moving somewhere, not making a backup</h2>
      <p>
        An export is the right tool for a backup or a one-off move into Obsidian or a repository.
      </p>
      <PostFigure src="/blog/pinto/import-from-apple-notes-sheet" width={1090} height={1260} maxWidth={420}
        alt="The Import from Apple Notes sheet in Pinto Notes on a Mac, with every note listed under its folder and ticked, and an Import button."
        caption="File, Import Notes, Import from Apple Notes in Pinto Notes. Apple Notes isn't changed." />
      <p>
        On a Mac, <a href="/blog/import-your-notes">File, Import Notes, Import from Apple Notes</a> brings over the notes you pick in one go, in their
        folders, with tables and pictures. Be aware of what it leaves behind: other attachments and locked notes stay in Apple Notes.
        Then File, Export All Notes saves a zip of Markdown files in their folders, with pictures linked from a Files folder. Each file
        starts with the note&apos;s dates and tags. The notes stay in Pinto Notes as Markdown you can edit on Mac and iPhone, and export
        again any time. Your AI can read and edit them with your approval: <a href="/blog/connect-chatgpt-to-your-notes">connecting your AI</a> takes
        a couple of minutes.
        The <a href="/templates">templates</a> give your AI a ready note to work in, like <a href="/templates/meeting-notes">meeting notes</a>.
      </p>
      <p>
        If you want to script Apple Notes, AppleScript and Shortcuts are the available routes, with their own limits.
      </p>
    </PostPage>
  );
}
