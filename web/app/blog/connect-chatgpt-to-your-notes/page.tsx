import { NoteMoment } from "@/lib/NoteMoment";
import { AIConnect } from "@/lib/AIConnect";
import { PostPage, postMetadata } from "@/lib/PostPage";
import { PostCta } from "@/lib/PostCta";
import { Answer, Keep, Path, PostFigure, Steps } from "@/lib/PostParts";
import { CHATGPT_PLUGIN_URL, CLAUDE_DIRECTORY_URL, MCP_URL, ON_DEVICE } from "@/lib/facts";

export const dynamic = "force-static";
export const metadata = postMetadata("connect-chatgpt-to-your-notes");

// Rewritten answer first on 12 October 2026: the same facts as the 2 October version, no new claims about
// ChatGPT or Claude. ChatGPT's side follows OpenAI's Developer mode guide and Connect and test your plugin
// (developers.openai.com), the OpenAI community thread of 28 September 2026 and TechCrunch's DevDay report
// of 29 September; it was not rechecked in a Plus account. Pinto Notes' side checked on main on 12 October:
// Settings, AI is titled Connect an AI (SettingsView.swift, ConnectAI.swift); the guide's button is "Copy
// Address and Open <AI>" (ConnectGuide.swift); the ask is "Allow ChatGPT to use your notes?" with Allow
// and Don't Allow (one Allow means read and edit since 30 Oct 2026; no read-only choice) (ConnectAI.swift, ConnectAsks.swift, NoteDetailView.swift); Add to
// Claude Code (ConnectAI.swift); Disconnect (ConnectAI.swift); Show Version History (RootView.swift); the
// connect page's "No device with Pinto Notes? Use your recovery key" (web/app/connect/ConnectScreens.tsx).
// 28 October 2026: the Pinto Notes plugin was published in ChatGPT's plugin directory; the ChatGPT steps now use it
// (its page read first-hand that day). Mac 1.2.33 (28 Oct) replaced the in-app walk-through with one step, "Open Pinto Notes in
// ChatGPT" (PN dev). The ChatGPT button's label for a new user is unverified, so the post doesn't quote it. Developer mode stays only as the route for other custom apps.
// 5 December 2026: connecting is in the browser since 29 October (lib/connect-browser.ts): pintonotes.com/connect, sign in
// or sign up (email code, Google or Apple), Allow once for read and edit. The device is only the fallback, when the
// browser can't unlock the notes (HERE_WORDS in supabase/functions/mcp/oauth.ts). The Mac-number steps, the app's Allow
// sheet picture (SHOTS.consent) and the old steps picture (SHOTS.connectChatGPT, the default hero) are gone.
//
// Experiment B60 (5 Dec 2026, blog-growth/EXPERIMENTS.md, research/connect-chatgpt-deep-pass-2026-12-05.md): in 28 days,
// 4 of about 17 human entrants came from a ChatGPT answer (utm_source=chatgpt.com), and 2 of those 4 pressed the answer
// card's Download for iPhone; nobody else did. The answer ended by sending readers to Allow in the Mac app, and the table
// said the Mac app was needed: false for a month, and a turn-away for the Windows half of the desktop readers. The answer now
// gives the three real steps first, the plugin link in step 1, then the same card; the plugin page picture replaces the
// old steps picture under it. Read by position "answer".

const FAQ = [
  { q: "Which ChatGPT plans can add Pinto Notes?", a: [
    "Pinto Notes has been in ChatGPT's plugin directory since 28 October 2026, so you add it like any other plugin, without Developer mode. OpenAI decides which plans, countries and workspaces get directory plugins, and in a Business or Enterprise workspace an admin may have to allow it. If you can't find Plugins in ChatGPT, that's the place to check.",
  ] },
  { q: "Does it work in the ChatGPT app on my phone?", a: [
    "Connect Pinto Notes once, in ChatGPT on the web. We haven't checked the ChatGPT phone apps with it yet, so treat phone access as unverified for now.",
  ] },
  { q: "Why don't I see Create MCP App in ChatGPT?", a: [
    "You don't need it for Pinto Notes any more: it's in the plugin directory. For other custom apps, Developer mode is probably off. Turn it on in Settings, Security and login (chatgpt.com/settings/security), then go back to Plugins and choose + again. Without it, the menu only offers Create plugin and Upload plugin. That fix comes from a ChatGPT Pro user on OpenAI's community forum on 28 September 2026, not from OpenAI's docs.",
  ] },
  { q: "Can ChatGPT delete my notes?", a: [
    "Yes: one Allow lets it read and edit your notes, except locked notes. A deleted note goes to Recently Deleted for 30 days, and every change keeps the previous version in the note's history, so you can undo it.",
  ] },
];

const PROMPTS = [
  "Search my Pinto Notes and tell me what I wrote most recently.",
  "Plan 4 days in Lisbon for us and save it to my notes.",
  "What did I write about the kitchen measurements?",
  "Turn my meeting notes into a checklist of next steps.",
  "Add today's standup to my work notes.",
].join("\n");

export default function Page() {
  return (
    <PostPage
      slug="connect-chatgpt-to-your-notes"
      intro={<>
        You talk to ChatGPT all day, and none of it reaches your notes. You plan a trip in a chat, copy the good parts into
        Apple Notes by hand, and the next chat knows nothing about it. Here&apos;s what ChatGPT can do with the notes apps you
        probably use, where each one stops, and a setup where its changes land in your notes.
      </>}
      answer={
        <Answer jump={[
          { href: "#today", label: "What ChatGPT can do today" },
          { href: "#missing", label: "What's missing" },
          { href: "#which", label: "Which AI, and what you need" },
          { href: "#chatgpt", label: "ChatGPT step by step" },
          { href: "#create-mcp-app-missing", label: "Create MCP App missing" },
          { href: "#claude", label: "Claude" },
          { href: "#control", label: "You stay in control" },
        ]}>
          <p>
            It depends on where your notes live. ChatGPT can&apos;t save to Apple Notes, and its Notion and Google Drive connectors
            search, with editing depending on your plan. For notes ChatGPT can search, write and edit from any chat, connect Pinto Notes:
          </p>
          <p className="label"><strong>Connect ChatGPT in three steps</strong></p>
          <ol>
            <li>Open <a href={CHATGPT_PLUGIN_URL} rel="noopener">the Pinto Notes plugin in ChatGPT</a> and press its connect button.</li>
            <li>A page on pintonotes.com opens. Sign in there, or sign up, with an email code, Google or Apple.</li>
            <li>Choose Allow. ChatGPT can now search, read, write and edit your notes, except locked notes.</li>
          </ol>
          <p>Connecting works in any browser. To read your notes and see each change ChatGPT makes, use Pinto Notes on iPhone or Mac.</p>
          {/* Experiment B1 (13 Nov 2026): the download where readers are, not only at the end. B60 (5 Dec 2026): after the steps. */}
          <PostCta slug="connect-chatgpt-to-your-notes" position="answer" title="Notes ChatGPT can search, write and edit.">
            <p>Pinto Notes works like Apple Notes on iPhone and Mac. Connect it to ChatGPT once, and every change ChatGPT makes has an Undo.</p>
          </PostCta>
        </Answer>
      }
      hero={<PostFigure priority src="/blog/news/chatgpt-pinto-notes-plugin" width={1482} height={736} maxWidth={640}
        alt="The Pinto Notes plugin page in ChatGPT, with Manage and Try in chat buttons above three example requests about to-do lists and a Lisbon trip note."
        caption="The Pinto Notes plugin in ChatGPT, where step 1 starts. Screenshot: ChatGPT." />}
      faq={FAQ}
    >
      <h2 id="today">What ChatGPT can do with your notes today</h2>
      <div className="tableWrap">
        <table>
          <thead>
            <tr><th scope="col">Where your notes are</th><th scope="col">What ChatGPT can do</th><th scope="col">Where it stops</th></tr>
          </thead>
          <tbody>
            <tr><th scope="row">Apple Notes</th><td>On a Mac, look at the note you have open. With Apple Intelligence, rewrite text you select in a note.</td><td>Can&apos;t search your notes, save a change, or reach them from your phone or the web</td></tr>
            <tr><th scope="row">Notion</th><td>Search and read pages through ChatGPT&apos;s Notion connector</td><td>What it can change depends on your plan and workspace</td></tr>
            <tr><th scope="row">Google Docs and Drive</th><td>Search and read files through the Google Drive connector</td><td>Editing depends on your plan and how your admin set it up</td></tr>
            <tr><th scope="row">Pinto Notes</th><td>Search, read, write and edit your notes from any chat, with your OK</td><td>You open the notes in the app on iPhone or Mac; there&apos;s no Windows, Android or web app</td></tr>
          </tbody>
        </table>
      </div>
      <PostFigure src="/blog/apple/apple-dts-notes-api-answer" width={1176} height={720} maxWidth={560}
        alt="An Apple Developer Forums thread where an Apple engineer answers No to whether there is an API for Apple Notes."
        caption="Apple's own answer on its developer forums. Image: Apple." />
      <p>
        Apple Notes is the one most people have, and it&apos;s the most closed: Apple has no API for it, so nothing outside your Mac can
        get in.
      </p>

      <h2 id="missing">What&apos;s missing</h2>
      <p>
        Even where ChatGPT can read your notes, it mostly reads. The plan you made together stays in the chat. Next week you open a new
        chat and explain it all again, and if you switch to Claude, it starts from zero.
      </p>
      <p>
        What you actually want is one notebook that ChatGPT can read and write, that you can open like any note (on your iPhone or Mac), and that Claude sees too. Pinto Notes is built for that, and it works with ChatGPT and Claude.
      </p>
      <AIConnect caption="The goal: ChatGPT and Claude working in the same notes." />

      <h2 id="which">Which AI, and what you need</h2>
      <PostFigure src="/blog/news/openai-chatgpt-mcp-request-diagram" width={1000} height={480} maxWidth={560}
        alt="OpenAI's diagram: a question in ChatGPT goes through an MCP server to a ticketing system and comes back as an answer."
        caption="How MCP works, in OpenAI's own example. Image: OpenAI." />
      <p>
        MCP (Model Context Protocol) is an open standard that lets an assistant find, read and change things in another app. Once
        Pinto Notes is connected, the assistant can search your notes, read them, write new ones and edit the ones you have. Every
        assistant needs a Pinto Notes account, and the sign-in page can make one. You read the notes in Pinto Notes on iPhone or
        Mac. It&apos;s free: <a href="/download">download it here</a>.
      </p>
      <div className="tableWrap">
        <table>
          <thead>
            <tr><th scope="col">Assistant</th><th scope="col">Where you add it</th><th scope="col">Plan</th></tr>
          </thead>
          <tbody>
            <tr><th scope="row"><a href="#chatgpt">ChatGPT</a></th><td>Its plugin directory: Pinto Notes</td><td>Plans with plugins</td></tr>
            <tr><th scope="row"><a href="#claude">Claude</a></th><td>Its connector directory, or a custom connector</td><td>Every plan</td></tr>
            <tr><th scope="row"><a href="#claude-code">Claude Code and Codex</a></th><td>A command or a few lines of config, with an access token</td><td>Any</td></tr>
            <tr><th scope="row"><a href="#other">Other MCP apps</a></th><td>The server address, then sign in</td><td>Depends on the app</td></tr>
          </tbody>
        </table>
      </div>
      <p>
        Apple Notes can&apos;t be connected this way. On a Mac, ChatGPT can look at a note you have open, but it can&apos;t search your
        notes or save changes to them.
      </p>

      <h2 id="chatgpt">Connect ChatGPT</h2>
      <p>Pinto Notes is in ChatGPT&apos;s plugin directory, so this takes a couple of minutes and no developer settings. These steps are from ChatGPT on the web at chatgpt.com.</p>
      <Steps>
        <li>
          <strong>Open the Pinto Notes plugin in ChatGPT</strong>{" "}
          Use <a href={CHATGPT_PLUGIN_URL} rel="noopener">this link</a>, or open Plugins in ChatGPT&apos;s sidebar and search for
          Pinto Notes. In Pinto Notes on your Mac, choosing <Path steps={["Settings", "Connect an AI", "ChatGPT", "Open Pinto Notes in ChatGPT"]} />
          opens the same page.
        </li>
        <li>
          <strong>Connect it</strong>{" "}
          Press the connect button on the plugin&apos;s page. ChatGPT asks Pinto Notes for permission, and a page on pintonotes.com
          opens. Sign in there, or sign up, with an email code, Google or Apple. No password, and no app needed.
        </li>
        <li>
          <strong>Choose Allow</strong>{" "}
          The page shows who is asking and what is shared. Choose Allow, which lets ChatGPT read and edit your notes, except locked
          notes. The page takes you back to ChatGPT. If you didn&apos;t start this, choose Don&apos;t Allow.
        </li>
        <li>
          <strong>Try it</strong>{" "}
          Choose Try in chat, or start a new chat, add Pinto Notes from the tools menu, and ask &ldquo;Search my Pinto Notes and tell me what I wrote most recently.&rdquo;
        </li>
      </Steps>
      <p>
        If the browser can&apos;t unlock your notes, the page asks you to approve {ON_DEVICE} instead. With no device nearby, you
        can use your recovery key on that page, if you saved one.
      </p>
      <p>OpenAI renamed some of these pages in 2026. If you see Connectors or Apps instead of Plugins, it&apos;s the same place.</p>

      <h3 id="create-mcp-app-missing">If Create MCP App isn&apos;t there</h3>
      <p>
        You don&apos;t need this for Pinto Notes, which is in the directory. It&apos;s for adding other custom apps: if choosing + in
        Plugins only offers Create plugin and Upload plugin, Developer mode is off. Open
        chatgpt.com/settings/security, turn on Developer mode, go back to Plugins and choose + again. This comes from a{" "}
        <a href="https://community.openai.com/t/create-mcp-app-missing-from-plugins-menu-on-personal-chatgpt-accounts/1401436" rel="noopener">thread
        on OpenAI&apos;s community forum</a> on 28 September 2026, where a Pro user confirmed it for a teammate&apos;s account; OpenAI&apos;s
        docs only say to choose the plus button. In a Business or Enterprise workspace, Developer mode can also be switched off by the
        workspace&apos;s policy, so ask your admin if the toggle isn&apos;t there.
      </p>
      <p>
        Menu labels differ between accounts while OpenAI rolls changes out. We couldn&apos;t check the Developer mode steps in a Plus account
        after the September changes; they follow OpenAI&apos;s <a href="https://developers.openai.com/api/docs/guides/developer-mode" rel="noopener">Developer
        mode guide</a> and <a href="https://developers.openai.com/plugins/deploy/connect-chatgpt" rel="noopener">Connect and test your
        plugin</a>. If yours look different, the <a href="/help#connect">help page</a> is the quickest way to tell me.
      </p>

      <h3 id="devday-2026">What changed at DevDay 2026</h3>
      <PostFigure src="/blog/news/openai-devday-plugin-sidebar" width={1600} height={900} maxWidth={640}
        alt="A ChatGPT window with Canva opened from the sidebar as a plugin panel, asking What will you design today? above template cards for a sales presentation and Instagram posts."
        caption="A plugin opened as a panel beside the chat, one of the DevDay changes. Image: OpenAI." />
      <p>
        At DevDay on 29 September, OpenAI <a href="https://techcrunch.com/2026/09/29/openai-expands-chatgpts-plugins-with-app-like-interfaces-and-automations/" rel="noopener">announced</a> bigger
        plugins: a home in the sidebar, panels next to the chat, a Plugin Creator tool, a new way to submit to the plugin directory,
        per-plugin permission approval, and support for MCP Events, a proposed addition to MCP that lets a plugin start an automation
        when something happens in the connected app. OpenAI gave no dates for each plan. None of it changes the steps above: Pinto
        Notes connects as an MCP app you add yourself, and doesn&apos;t use the new panels or MCP Events yet.
      </p>

      <h2 id="claude">Connect Claude</h2>
      <PostFigure src="/blog/news/anthropic-claude-connectors-directory" width={1600} height={900} maxWidth={700}
        alt="The Connectors directory in the Claude app, listing apps such as Asana, Canva, Gmail, Google Calendar, Google Drive, Linear and Notion."
        caption="Claude's connector directory, where Pinto Notes is listed. Image: Anthropic." />
      <p>
        Pinto Notes is in Claude&apos;s connector directory. Open <a href={CLAUDE_DIRECTORY_URL} rel="noopener">its
        listing</a> on claude.ai or in the Claude desktop app, choose Connect to Claude, then sign in on pintonotes.com and choose Allow. In Connect
        an AI, Claude gives you the same link. Once it&apos;s added, Claude&apos;s phone apps can use it too. On Team and Enterprise an Owner
        may need to allow it for the organization first.
      </p>
      <p>
        If your Claude app doesn&apos;t show the listing, add <code>{MCP_URL}</code> as a custom connector instead, under Customize,
        Connectors. That works on every Claude plan, and the free plan includes one custom connector.
      </p>

      <h2 id="claude-code">Claude Code and Codex</h2>
      <PostFigure src="/blog/pinto/claude-code-standup-note" width={1250} height={540} maxWidth={620}
        alt="Standup notes in Pinto Notes on a Mac, with the line Claude Code just added tinted and a bar saying Claude Code changed 1 line, with Undo."
        caption="A standup note just after Claude Code added today's line." />
      <p>
        These use an access token instead of a sign-in. On a Mac, choose Claude Code in Connect an AI, then Add to Claude Code, or
        copy the command it shows. For Codex, Pinto Notes gives you a few lines to paste into <code>~/.codex/config.toml</code>.{" "}
        <a href="/blog/notes-in-claude-code-and-codex">Using your notes from Claude Code and Codex</a> has the details.
      </p>

      <h2 id="other">Other MCP apps</h2>
      <PostFigure src="/blog/news/mcp-docs-architecture-diagram" width={1920} height={750} maxWidth={760}
        alt="The MCP architecture diagram: AI apps on the left connect through MCP to data, development tools and productivity tools on the right."
        caption="Any app that speaks MCP can connect the same way. Image: Model Context Protocol." />
      <p>
        Any other app that supports MCP connects the same way: add <code>{MCP_URL}</code>, sign in when it asks, then choose Allow.
        The <a href="/blog/mcp-server">Pinto Notes MCP server page</a> has the address, the sign-in and every tool.
      </p>

      <h2 id="control">You stay in control</h2>
      <NoteMoment
        me="Add what I still need to pack for Lisbon to my Packing note."
        reply="Added three things to Packing in Pinto Notes: adapter, sunscreen and the museum tickets."
        title="Packing"
        lines={[
          { text: "Passport", done: true },
          { text: "Rain jacket", done: true },
          { text: "Plug adapter (type F)", by: true },
          { text: "Sunscreen", by: true },
          { text: "Print museum tickets", by: true },
        ]}
        caption="When ChatGPT changes a note, the new lines are tinted and you can undo the change."
      />
      <ul>
        <li>Nothing is shared until you sign in on pintonotes.com and choose Allow.</li>
        <li>You allow each assistant one at a time.</li>
        <li>When an assistant changes a note, Pinto Notes shows what changed, with Undo, and keeps the previous version in the note&apos;s history (File, Show Version History).</li>
        <li>Connect an AI lists everything that&apos;s connected. Choose Disconnect, and it loses access right away.</li>
      </ul>
      <p>
        ChatGPT says apps can come with elevated risk, and OpenAI&apos;s Developer mode guide spells it out: the model can make mistakes
        on write actions, and a malicious server could try to take your data. That&apos;s why Pinto Notes asks you to allow each app, shows every change with Undo, and keeps every earlier version.
      </p>

      <h2 id="ask">Things to ask once it&apos;s connected</h2>
      <PostFigure src="/blog/pinto/habit-tracker-main-mac-light" width={1280} height={900} maxWidth={600}
        alt="The habit tracker template in Pinto Notes on a Mac: Today, 2 of 6 done, streaks for each habit, and a dot grid for the week."
        caption="The habit tracker template, which ChatGPT or Claude can fill in. Example data." />
      <Keep title="Five first things to ask" text={PROMPTS}
        note={<>For a to-do list you tick on your phone, ask ChatGPT to keep it as a checklist in one note.</>}>
        <ul>
          {PROMPTS.split("\n").map((p) => <li key={p}>&ldquo;{p}&rdquo;</li>)}
        </ul>
      </Keep>
      <p>
        Or start from a <a href="/templates">template</a>: a ready note, some with their own app, that ChatGPT or Claude can fill in, like
        the <a href="/templates/habit-tracker">habit tracker</a> or <a href="/templates/meeting-notes">meeting notes</a>.
      </p>
      <p>
        The best part comes later. Connect Claude too, and both work in the same notebook: tell ChatGPT about your trip on
        Monday, and on Wednesday Claude already knows where you wrote it down. You stop explaining yourself to every chat. The{" "}
        <a href="/templates/trip-plan">trip plan template</a> gives a trip its own note, with the days, the bookings and a packing list.
      </p>
      <p>
        Your prompts can live there too. A <a href="/blog/chatgpt-prompt-library-in-notes">prompt library kept as notes</a> gives ChatGPT one place to find them. To turn a messy capture into next steps, try the <a href="/blog/chatgpt-brain-dump-to-action-list">brain dump prompt</a>, which leaves your original note as you wrote it.
      </p>
    </PostPage>
  );
}
