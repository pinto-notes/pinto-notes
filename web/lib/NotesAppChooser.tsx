"use client";

import { useRef, useState } from "react";
import DownloadLink from "@/app/DownloadLink";
import { ALSO_PINTO, EMPTY, HEADING, PICKS, QUESTIONS, alsoPinto, pick, pickedEvent, type Answers } from "./notes-app-chooser";
import { SITE_EVENT } from "./open-in-app";
import { mailLink, sendLink } from "./platform";
import { APP_STORE_URL, SITE_URL } from "./site";
import s from "./notes-app-chooser.module.css";

/// Three questions and the app that fits the answers (lib/notes-app-chooser.ts says why and how it picks). When the pick is
/// Pinto Notes, or Pinto Notes is the second option, the download is right there: the Mac download on a Mac, the App Store
/// on an iPhone, the link by mail elsewhere. Every other pick links to its section of the post. Nothing is chosen at first,
/// so the page renders the same for everyone and nothing moves when it wakes up.
/// Tracking: each new pick sends blog_chooser_picked; the download links carry data-cta…, so a tap is a blog_cta_clicked
/// with position "chooser" (lib/posthog.ts).
export function NotesAppChooser({ slug }: { slug: string }) {
  const [answers, setAnswers] = useState<Answers>({});
  const sent = useRef(new Set<string>());
  const set = (patch: Answers) => {
    const next = { ...answers, ...patch };
    setAnswers(next);
    const p = pick(next);
    if (p && !sent.current.has(p)) {
      sent.current.add(p);
      window.dispatchEvent(new CustomEvent(SITE_EVENT, { detail: pickedEvent(window.location.pathname, slug, next, p) }));
    }
  };
  const p = pick(answers);
  const also = alsoPinto(answers, p);
  const cta = (action: string) => ({ "data-cta": slug, "data-cta-position": "chooser", "data-cta-action": action });
  const url = `${SITE_URL}/blog/${slug}`;
  const download = (
    <div className={s.get}>
      <DownloadLink className={`${s.button} pi-apple pi-not-ios`} {...cta("download_mac")}>Download Pinto Notes for Mac</DownloadLink>
      <div className="pi pi-ios">
        <a className={s.button} href={APP_STORE_URL} target="_blank" rel="noopener noreferrer" {...cta("app_store")}>Download for iPhone</a>
      </div>
      <div className="pi pi-other">
        <p className={s.fine}><strong>Pinto Notes is for iPhone and Mac.</strong> Send yourself the link to open on one.</p>
        <a className={s.send} href={mailLink(url)} onClick={(e) => sendLink(navigator, e, url)} {...cta("send_link")}>Send myself the link</a>
      </div>
    </div>
  );

  return (
    <section className={s.chooser} aria-labelledby="chooser-heading" data-notes-app-chooser="">
      <p id="chooser-heading" className={s.heading}>{HEADING}</p>
      {(Object.keys(QUESTIONS) as (keyof typeof QUESTIONS)[]).map((key) => (
        <div key={key} className={s.question} role="group" aria-labelledby={`chooser-${key}`}>
          <p id={`chooser-${key}`} className={s.label}>{QUESTIONS[key].label}</p>
          <div className={s.options}>
            {QUESTIONS[key].options.map(([value, text]) => (
              <button key={value} type="button" className={s.option} aria-pressed={answers[key] === value}
                onClick={() => set({ [key]: value } as Answers)}>{text}</button>
            ))}
          </div>
        </div>
      ))}
      <div className={s.result} role="status" aria-live="polite" data-testid="chooser-result" data-pick={p ?? ""}>
        {p ? (
          <>
            <p className={s.app}>{PICKS[p].app}</p>
            <p className={s.why}>{PICKS[p].why}</p>
            <p className={s.fine}>{PICKS[p].facts}</p>
            {p === "pinto" ? download : <a className={s.read} href={PICKS[p].href}>Read about {PICKS[p].app}</a>}
            {also ? (
              <div className={s.also} data-testid="chooser-also">
                <p className={s.why}>{ALSO_PINTO}</p>
                {download}
              </div>
            ) : null}
          </>
        ) : <p className={s.empty}>{EMPTY}</p>}
      </div>
    </section>
  );
}
