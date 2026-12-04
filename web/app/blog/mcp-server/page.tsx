import { Figure } from "@/lib/blog";
import { PostPage, postMetadata } from "@/lib/PostPage";
import { Answer, PostFigure } from "@/lib/PostParts";
import { PostCta } from "@/lib/PostCta";
import { SHOTS } from "@/lib/posts";
import { CHATGPT_PLUGIN_URL, CLAUDE_DIRECTORY_URL, MCP_URL, OLD_MCP_URL_STAYS } from "@/lib/facts";
import { MCP_TOOLS, type McpTool } from "@/lib/mcp-tools";
import { AGENT_INSTALLS } from "@/lib/agent-installs";

export const dynamic = "force-static";
export const metadata = postMetadata("mcp-server", { title: "Pinto Notes MCP server: address, sign-in and tools" });

// Experiment B59 (4 Dec 2026, blog-growth/EXPERIMENTS.md): most readers arrive from an MCP directory listing whose
// website link is this page (server.json, the plugins, the server card), on a desktop and often not a Mac. The page
// opened on a launch picture and the address, and said connecting needs the app and a number typed on a Mac. Connecting
// is in the browser since 17 Nov 2026 (lib/connect-browser.ts, sign up included), so the answer now gives the three steps
// first, then the download card: the app is where you read what your AI wrote. Read by position "answer".
const KIND: Record<McpTool["kind"], string> = { read: "reads", write: "changes", destructive: "changes; can remove or replace" };

export default function Page() {
  return (
    <PostPage
      slug="mcp-server"
      intro={<>Pinto Notes, the notes app for iPhone and Mac, has a remote MCP server built in. This page is for developers and anyone curious how it works: the address, how an AI app signs in and gets approved, and every tool it can call.</>}
      answer={
        <Answer jump={[
          { href: "#install", label: "Install in your AI tool" },
          { href: "#access", label: "How access works" },
          { href: "#tools", label: "Tools" },
        ]}>
          <p className="label"><strong>Connect it in three steps</strong></p>
          <ol>
            <li>Add <code>{MCP_URL}</code> to your AI as a remote MCP server or custom connector.</li>
            <li>Your browser opens pintonotes.com/connect. Sign in there, or sign up with an email code, Google or Apple.</li>
            <li>Choose Allow. Your AI can now search, read, write and edit your notes.</li>
          </ol>
          <p>
            Also listed: <a href={CLAUDE_DIRECTORY_URL} rel="noopener">Claude&apos;s connector directory</a> and{" "}
            <a href={CHATGPT_PLUGIN_URL} rel="noopener">the Pinto Notes plugin in ChatGPT</a>.
          </p>
          <p>Connecting needs no app, so it works from any computer. You read the notes, and each change your AI makes, in Pinto Notes on iPhone or Mac.</p>
          <PostCta slug="mcp-server" position="answer" title="See every change your AI makes, with Undo.">
            <p>Pinto Notes on your Mac or iPhone marks what your AI changed in a note, with Undo, and keeps the version before it. Free.</p>
          </PostCta>
        </Answer>
      }
      hero={<PostFigure priority src="/blog/news/anthropic-mcp-announcement" width={1600} height={900} maxWidth={800}
        alt="Anthropic's illustration for the launch of the Model Context Protocol: white paper-cut shapes on a terracotta background, joined by a black line to a single white circle."
        caption="MCP, the open standard Anthropic launched in 2024, which ChatGPT, Claude and the rest now use to reach other apps. Image: Anthropic." />}
    >
      <h2>The address</h2>
      <pre><code>{MCP_URL}</code></pre>
      <PostFigure src="/blog/amber-notes-connect-chatgpt-steps" width={1120} height={610} maxWidth={560}
        alt="Pinto Notes' Connect ChatGPT steps: turn on Developer mode, add Pinto Notes in Plugins, paste the address and choose OAuth, with a Copy Address and Open ChatGPT button."
        caption="Pinto Notes copies the address for you when you connect ChatGPT." />
      <p>{OLD_MCP_URL_STAYS}</p>
      <ul>
        <li>Transport: MCP Streamable HTTP, answering with JSON. There is no server-sent stream; clients post each request.</li>
        <li>Protocol versions: 2025-11-25, 2025-06-18, 2025-03-26 and 2024-11-05.</li>
        <li>Server name: <code>pinto-notes</code>. It sends instructions on <code>initialize</code> that tell the model how the notes are laid out.</li>
      </ul>

      <h2 id="access">How access works</h2>
      <p>There are two ways in. Both need a Pinto Notes account, and both are approved by the person.</p>
      <p className="label"><strong>Sign in with OAuth (ChatGPT, Claude and other apps)</strong></p>
      <ol>
        <li>An unauthenticated request gets a 401 with a <code>WWW-Authenticate</code> header pointing to the protected resource metadata, at the address above plus <code>/.well-known/oauth-protected-resource</code>.</li>
        <li>The client registers itself (dynamic client registration) and starts OAuth 2.1 with PKCE (S256). Scopes are <code>notes:read</code> and <code>notes:write</code>.</li>
        <li>The authorization server metadata is at the address above plus <code>/.well-known/oauth-authorization-server</code>.</li>
        <li>
          The authorization step opens <code>pintonotes.com/connect</code>. The person signs in there, or signs up, with an email
          code, Google or Apple. The page says who is asking and what is shared, and they choose Allow. No
          app or device is needed. An account with Advanced protection keeps its key on its devices only, so it approves in Pinto
          Notes on iPhone or Mac instead, or on the page with its recovery key.
        </li>
        <li>The client gets an access token (valid for an hour) and a refresh token. The tokens only open this server.</li>
      </ol>
      <p className="label"><strong>Access token (Claude Code, Codex and scripts)</strong></p>
      <p>
        In Pinto Notes, Settings, Connect an AI, Claude Code or Codex creates a token starting with <code>pane_</code> that can read
        and edit. Send it as <code>Authorization: Bearer pane_…</code>. The <a href="/blog/notes-in-claude-code-and-codex">Claude Code
        and Codex guide</a> has the exact setup.
      </p>
      <Figure shot={SHOTS.connectList} caption="Settings, Connect an AI: guided setup for each app, and everything that's connected." />
      <p>
        Every connection shows up in Pinto Notes under Connected, and the person can disconnect it at any time. Each tool call runs as
        that person, with row-level security, so a token can only ever reach its owner&apos;s notes. Calls are rate limited per account.
      </p>
      <p>
        Notes are encrypted on the person&apos;s devices before they reach the server. Approving a connection gives it a copy of the
        notes&apos; key, locked with a secret derived from its own token. During each request the server unlocks the key in memory,
        decrypts what the call needs, and drops it when the request ends; disconnecting deletes that copy. Locked notes stay out of
        reach, since their key comes from the notes password. <a href="/blog/encrypted-notes-app-for-ai">An encrypted notes app your AI can use</a> explains the trade-off.
      </p>

      <h2>What happens to changes</h2>
      <PostFigure src="/blog/amber-notes-version-history-chatgpt" width={1800} height={1200} maxWidth={640}
        alt="Version history for a Groceries note on a Mac: ChatGPT's version from 4:35 is selected, with the lines it differs on tinted and a Restore This Version button."
        caption="Each change keeps the version before it, with who made it." />
      <ul>
        <li>Every edit keeps the previous version. <code>history</code> lists them and <code>restore</code> puts one back.</li>
        <li>In the app, the person sees what an AI changed, with Undo.</li>
        <li>Deleted notes go to Recently Deleted for 30 days and can be brought back with <code>restore</code>.</li>
              </ul>

      <h2 id="tools">Tools</h2>
      <PostFigure src="/blog/news/openai-chatgpt-mcp-request-diagram" width={1000} height={480} maxWidth={600}
        alt="OpenAI's diagram of an MCP request: ChatGPT asks what the status of ticket 123 is, the question passes through an MCP server to a ticketing system, and ChatGPT answers that ticket 123 is open."
        caption="What a tool call is, in OpenAI's own diagram. With Pinto Notes, the system on the right is your notes. Image: OpenAI." />
      <p>
        The tools treat your notes like a folder of files, the way coding agents already work. Each note is a markdown file with a
        path, like <code>Work/Acme.md</code>, and its first line is the title. A note&apos;s sub-notes and attached files sit in a
        folder with its name, like <code>Work/Acme/Agenda.md</code>. Checklists are <code>- [ ]</code> lines, and tables are markdown
        tables.
      </p>
      <PostFigure src="/blog/amber-notes-claude-edit-lisbon-note" width={865} height={555} maxWidth={520}
        alt="A Lisbon note's Plan checklist with one line, Late checkout requested, confirm by 10 May, tinted, and a bar saying Claude changed 1 line, with Undo."
        caption="One edit changes one line, and the rest of the note stays as it was." />
      <p>
        <code>edit</code> is an exact search and replace, like a coding agent&apos;s Edit. The AI has to read a note with{" "}
        <code>fetch</code> before it changes it, and an edit is refused if the note changed since. That covers ticking a checklist
        item, adding a row to a table and fixing a sentence, without rewriting the rest of the note.
      </p>
      <PostFigure src="/blog/pinto/habit-tracker-main-mac-light" width={1280} height={900} maxWidth={600}
        alt="A habit tracker app inside a Pinto Notes note on a Mac: 2 of 6 habits done today, a dot grid for the week, and each habit with its streak."
        caption="A note's app, which the same tools read and change. Example data." />
      <p>
        A note can also hold an app: a small React project at a path like <code>Work/Habits.app/</code>, with its data in{" "}
        <code>data.json</code>. The same tools read and change it, and <code>see_app</code> shows what it looks like.
        The <a href="/templates">templates</a> include ready ones, like the <a href="/templates/habit-tracker">habit tracker</a>, and each page has the prompt that sets one up.
      </p>
      <PostFigure src="/blog/amber-notes-allow-chatgpt-access" width={880} height={986} maxWidth={400}
        alt="Pinto Notes asking whether ChatGPT may use your notes, naming OpenAI as where the notes go, with Allow and Don't Allow buttons."
        caption="Nothing is shared until you choose Allow." />
      <ul>
        {MCP_TOOLS.map((t) => (
          <li key={t.name}><code>{t.name}</code> ({KIND[t.kind]}). {t.description}</li>
        ))}
      </ul>
      <p>
        <code>search</code> and <code>fetch</code> follow the shape ChatGPT expects for searching and reading. Every tool carries MCP
        annotations (<code>readOnlyHint</code>, and <code>destructiveHint</code> where it applies), so clients can ask before a change.
      </p>

      <h2 id="install">Install in your AI tool</h2>
      <p>
        Each of these adds the address above. The first time the tool connects, your browser opens pintonotes.com/connect: sign in
        there, or sign up, and choose Allow. The app isn&apos;t needed to connect; it&apos;s where you read the notes.
      </p>
      <PostFigure src="/blog/news/anthropic-claude-code-terminal" width={920} height={920} maxWidth={400}
        alt="Claude Code's welcome screen in a terminal window on an orange background, with an empty prompt waiting for input."
        caption="Claude Code, where the server is added with one command. Image: Anthropic." />
      {AGENT_INSTALLS.map((x) => (
        <section key={x.tool} aria-label={x.tool}>
          <p className="label"><strong>{x.tool}</strong></p>
          {x.code && <pre><code>{x.code}</code></pre>}
          {x.steps && <ol>{x.steps.map((s) => <li key={s}>{s}</li>)}</ol>}
          <p>{x.signIn}</p>
          {x.alt && <><p>{x.alt.text}</p><pre><code>{x.alt.code}</code></pre></>}
        </section>
      ))}
      <p className="label"><strong>With a token instead of signing in</strong></p>
      <p>
        Any of these tools can use an access token instead. In Pinto Notes, open Settings, Connect an AI, Codex, and choose Create
        Access Token. The token works in any MCP client; send it as an <code>Authorization: Bearer pane_…</code> header, the way the{" "}
        <a href="/blog/notes-in-claude-code-and-codex">Claude Code and Codex guide</a> shows. It&apos;s shown once, so keep it private.
      </p>

      <h2>Connect it</h2>
      <PostFigure src="/blog/news/anthropic-claude-connectors-directory" width={1600} height={900} maxWidth={720}
        alt="Claude's Connectors window, from Anthropic's announcement: a grid of apps to connect, including Asana, Atlassian, Canva, Gmail, Google Calendar, Google Drive, Linear and Notion, each with a plus or a tick."
        caption="Claude's connector directory, where Pinto Notes is listed. Image: Anthropic." />
      <ul>
        <li>Claude: <a href={CLAUDE_DIRECTORY_URL} rel="noopener">Pinto Notes in Claude&apos;s connector directory</a>, then Connect to Claude.</li>
        <li><a href="/blog/connect-chatgpt-to-your-notes">Connect ChatGPT or Claude to your notes</a>: add the address as a custom app in ChatGPT, or as a custom connector in an older Claude app.</li>
        <li><a href="/blog/notes-in-claude-code-and-codex">Use your notes from Claude Code and Codex</a>: one command, or a few lines of config.</li>
        <li><a href="#install">Gemini CLI and VS Code</a>: the steps for each are above.</li>
        <li>Anything else that speaks MCP: add the address and sign in when it asks.</li>
      </ul>
      <p>
        Choosing a notes app for an agent? <a href="/blog/best-ai-notes-app">Best AI notes app in 2026</a> compares
        seven. Coming from Apple Notes? It has no API. The available routes run on a Mac and cannot reach your phone. <a href="/blog/obsidian-mcp">Obsidian MCP servers compared</a> does the
        same for Obsidian vaults.
      </p>
      <p>
        The server is open source. Read it in <a href="https://github.com/pinto-notes/pinto-notes/tree/main/supabase/functions/mcp" rel="noopener">supabase/functions/mcp</a> on GitHub.
      </p>
    </PostPage>
  );
}
