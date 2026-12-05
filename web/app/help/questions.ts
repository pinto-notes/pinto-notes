import { CHATGPT_PLUGIN_URL, MCP_URL, ON_DEVICE, OLD_MCP_URL_STAYS } from "@/lib/facts";
import { APP_STORE_LIVE, NOTE_APPS_LIVE, SUPPORT_EMAIL } from "@/lib/site";
/// The Help page's questions. Short answers, accurate to the app as it ships. `more` links the
/// blog post that covers the question in full.
export type QA = { id: string; q: string; a: string[]; more?: { href: string; text: string } };

export const FAQ: QA[] = [
  { id: "what", q: "What is Pinto Notes?", a: [
    "Pinto Notes is a free, open-source notes app for iPhone and Mac that ChatGPT, Claude, Claude Code and Codex can search, read and edit, with your approval. It works like Apple Notes, imports your Apple Notes on the Mac, and syncs between iPhone and Mac.",
  ], more: { href: "/", text: "See how it works" } },
  { id: "import", q: "How do I import my Apple Notes?", a: [
    "On your Mac, choose File → Import from Apple Notes. Import everything, or pick the notes you want. Folders, tables and pictures come along, checklists and pins too when Pinto Notes has Full Disk Access, and nothing in Apple Notes is changed.",
    "On iPhone, share a note from Apple Notes to Pinto Notes. Or import on your Mac, and everything shows up on your iPhone a second later.",
  ], more: { href: "/blog/import-your-notes", text: "How to move from Apple Notes, step by step" } },
  { id: "connect", q: "How do I connect ChatGPT, Claude, Claude Code or Codex?", a: [
    "Claude: Amber Notes is in Claude's connector directory. Open https://claude.ai/directory/amber-notes, choose Connect to Claude, then sign in and choose Allow. Do it once, on claude.ai or in the Claude desktop app, and Claude's phone apps can use it too.",
    `ChatGPT: Pinto Notes is in ChatGPT's plugin directory. Open ${CHATGPT_PLUGIN_URL} and connect it, then sign in and choose Allow. In Pinto Notes, Settings → Connect an AI → ChatGPT opens the same page.`,
    `Adding it yourself, or Claude doesn't show the listing? The address is ${MCP_URL}; in Claude, add it as a custom connector. ${OLD_MCP_URL_STAYS}`,
    `When your AI asks for permission, pintonotes.com/connect opens in your browser. Sign in, or sign up, with an email code, Google or Apple, and choose Allow. One Allow lets it read and edit your notes, except locked notes. If the browser can't unlock your notes, you approve ${ON_DEVICE} instead.`,
    "Claude Code gets a one-line command with a token of its own, and Codex a few lines for its config file. Any other app that supports MCP connects with the address and a sign-in too.",
  ], more: { href: "/blog/connect-chatgpt-to-your-notes", text: "How to connect ChatGPT to your notes" } },
  { id: "ai-tools", q: "Can I use Pinto Notes in Gemini CLI or VS Code?", a: [
    `Yes. One command adds the address ${MCP_URL}, then you sign in to Pinto Notes in your browser the first time. Claude Code also has a plugin, and Codex takes one command too.`,
  ], more: { href: "/blog/mcp-server#install", text: "Install Pinto Notes in your AI tool" } },
  { id: "apple-notes-ai", q: "Can ChatGPT or Claude use my notes in Apple Notes?", a: [
    "Only in a limited way, and only on a Mac: Apple Notes has no public API, so AI apps can't reach your notes in iCloud. Pinto Notes has an MCP server built in, so once you import your notes, ChatGPT and Claude can use them from any device.",
  ], more: { href: "/blog/best-ai-notes-app", text: "The best AI notes apps, compared" } },
  { id: "ai-access", q: "Can my AI see all my notes?", a: [
    "Only once you connect it and choose Allow on pintonotes.com/connect. Then it can read and edit every note except locked ones: our server opens the notes it asks for in memory, during its requests. Every change an AI makes keeps the previous version, and you can disconnect any assistant in Settings at any time.",
  ], more: { href: "/blog/mcp-server", text: "How the Pinto Notes MCP server works" } },
  { id: "free", q: "Is it free?", a: [
    "Yes. Pinto Notes is free, with no ads and no tracking in the app. It's also open source, so anyone can read the code.",
  ] },
  { id: "devices", q: "Which devices does it work on?", a: [
    APP_STORE_LIVE ? "Mac (macOS 26 or later) and iPhone." : "Mac (macOS 26 or later) and iPhone. The iPhone app is coming to the App Store soon.",
  ] },
  { id: "sync", q: "Does it sync between iPhone and Mac?", a: [
    "Yes. Your notes live in the cloud. Sign in with the same account on your Mac and iPhone, and a change on one shows up on the other in about a second, even while you're typing.",
  ] },
  { id: "new-device", q: "I have a new iPhone or Mac. How do I get my notes?", a: [
    "Sign in, and your notes open. Nothing else is needed, and there is no wait after a password reset. If the device has been signed in for more than an hour without your notes, it asks you to sign in once more. Every device of yours shows \"A new device opened your notes\", and we email you.",
    "If you still have Advanced protection on (we're retiring it), a new device needs your key first: from iCloud Keychain, from a device that has your notes (Settings → Security → Add a device), or from your recovery key.",
    "If your account is from before signing in could open your notes, the app asks you once which way you want it. Until you answer, a new device is added as with Advanced protection.",
  ] },
  { id: "storage", q: "Where are my notes stored?", a: [
    "On each device you're signed in on, and, encrypted, on Supabase's servers in Frankfurt, Germany, in the EU. Your notes are encrypted on your devices before they sync. We keep a locked copy of your key so that signing in opens your notes on a new device. That means we could open your notes if we had to, for example under a court order, and so could someone who gets into your account. Some details, such as dates, sizes and folder structure, stay readable. The Privacy & Security page lists all of it.",
  ], more: { href: "/blog/encrypted-notes-app-for-ai", text: "How encryption works with ChatGPT and Claude" } },
  { id: "offline", q: "Does it work offline?", a: [
    "Yes. Your notes are on your device too, so you can read and write without a connection. Your edits stay on the device and sync when you're back online. If the same note changed somewhere else in the meantime, the newer edit wins and the other is kept as a copy, so nothing is lost.",
  ] },
  ...(NOTE_APPS_LIVE ? [{ id: "apps", q: "How do I make a note an app?", a: [
    "Your AI makes it. Connect ChatGPT, Claude, Claude Code or Codex first (Settings → Connect an AI). Then open a note, choose More (•••) → Make It an App…, and send the words it gives you to your AI. Or just ask your AI: \"In Pinto Notes, make my note Habits an app.\"",
    "The note then opens as the app: a habit tracker you tick, a budget that adds up. Ask your AI to change it whenever you like. More (•••) → App Info… has the version before and Remove App, and the note itself is never deleted.",
    "An app runs inside Pinto Notes and can't reach the internet unless you allow an address. What it saves is encrypted and synced like your notes.",
  ] }] : []),
  { id: "collaborate", q: "How do I share a note so we can both edit it?", a: [
    "On a Mac, open the note, click Share in the toolbar, choose Collaborate and then Invite People…. On iPhone, tap More (…) → Share → Collaborate… → Invite People….",
    "Send the link to the people you want. They open it in Pinto Notes, signed in, and see your changes as you type. Choose whether people with the link can edit or only view, and remove anyone from the same place.",
  ] },
  { id: "share", q: "How do I share a note as a web page, and stop sharing?", a: [
    "On a Mac, click Share, choose Web Page and then Publish Web Page…. On iPhone, tap More (…) → Share → Share Link…. The link is copied, and anyone with it can read the note. It updates as you write.",
    "To stop, choose Stop Publishing on the Mac, or Stop Sharing on iPhone, and the page is gone.",
  ] },
  { id: "delete", q: "How do I delete my account?", a: [
    "Open Settings → Account and choose Delete Account…. Your account and all your notes are deleted, and this can't be undone.",
    `Can't get into the app? Write to ${SUPPORT_EMAIL} from the account's email address and I'll delete it for you.`,
  ] },
  { id: "report-page", q: "How do I report a shared page?", a: [
    `Every shared page ends with a "Report this page" link. Choose it and say what's wrong. Or write to ${SUPPORT_EMAIL} with the page's address.`,
    "Reports are reviewed within 24 hours, and pages that break the terms of use are taken down.",
  ], more: { href: "/terms", text: "Terms of use" } },
  { id: "feedback", q: "How do I report a bug or suggest a feature?", a: [
    "Open an issue on GitHub. Say what happened and what you expected, and a screenshot helps. Ideas are welcome there too.",
  ] },
];
