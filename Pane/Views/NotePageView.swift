import ImageIO
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import WebKit

/// The locked web view a note's page runs in (prototype; see NotePage).
///
/// - JavaScript runs and reaches the internet like a web page: fetch, XMLHttpRequest, WebSocket and
///   images to any https or wss address, with no prompt (2026-11-14). The Content Security Policy
///   and content rule list refuse everything else (plain http, file:, other schemes), and the
///   navigation policy allows only the page itself. No cookies or storage outlive the view.
/// - The page gets one note's data as `window.amber.note` and nothing else of the app.
/// - It changes the note only through `amber.update(op)`, a message the app checks and applies to
///   the markdown (NotePage.apply). It can't run anything in the app or edit text freely.
@MainActor
final class NotePageSandbox: NSObject, WKScriptMessageHandlerWithReply, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    let webView: WKWebView
    /// Applies a page's edit to the note; throws to tell the page why not.
    var onUpdate: (NotePage.Op) throws -> Void = { _ in }
    /// The page's own data and files (amber.store, amber.files): returns the reply.
    var onData: @MainActor (Any) async throws -> [String: Any] = { _ in throw NotePage.OpError("Not available.") }
    /// The page has drawn its first frame: shown from then on, so it never flashes blank.
    var onReady: () -> Void = {}
    /// It threw while loading, or drew nothing: the reasons.
    var onFailure: ([String]) -> Void = { _ in }
    /// A text field in the page gained or lost focus (the app keeps receipts out of its way).
    var onFocus: (Bool) -> Void = { _ in }
    /// The page's web content process ended (iOS ends a background app's when it needs the memory):
    /// the view loads the page again. WebKit's own reload is a navigation the sandbox refuses.
    var onEnded: () -> Void = {}
    /// Requests and navigations the sandbox stopped (for the Dev readout and tests).
    private(set) var blocked: [String] = []

    /// The internet (https, wss) is open to the app like to any web page, and so are eval and
    /// workers (2026-11-14): neither reaches anything the page's own scripts can't, since the page
    /// already runs any inline script, and a worker has no bridge to the note. Frames, plugins,
    /// forms and a <base> stay off (they would take the app out of its note).
    /// Pinto's scheme names (pinto-app:, pinto-lib:, pinto-file:, 2026-11-14) next to the amber ones,
    /// which older apps use.
    static let policy = ("default-src 'none'; script-src 'unsafe-inline' 'unsafe-eval' 'wasm-unsafe-eval' amber-app: amber-lib: blob: https:; style-src 'unsafe-inline' amber-app: amber-lib: https:; img-src data: blob: amber-app: amber-file: https:; font-src data: amber-app: https:; media-src data: blob: amber-app: amber-file: https:; "
        + "connect-src amber-app: https: wss:; frame-src 'none'; child-src 'none'; worker-src amber-app: blob:; object-src 'none'; manifest-src 'none'; form-action 'none'; base-uri 'none'")
        .replacingOccurrences(of: "amber-app:", with: "pinto-app: amber-app:")
        .replacingOccurrences(of: "amber-lib:", with: "pinto-lib: amber-lib:")
        .replacingOccurrences(of: "amber-file:", with: "pinto-file: amber-file:")

    /// Everything is blocked but the internet over TLS (https, wss) and the app's own schemes: the
    /// note's files (amber-file:, served from this device), the libraries and the app's files. The
    /// page's own document is given as a string, not loaded.
    static let rules = #"[{"trigger":{"url-filter":".*"},"action":{"type":"block"}},{"trigger":{"url-filter":"^https:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^wss:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^amber-file:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^amber-lib:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^amber-app:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^blob:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^pinto-file:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^pinto-lib:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^pinto-app:"},"action":{"type":"ignore-previous-rules"}}]"#
    private static var compiled: WKContentRuleList?

    /// One sandbox made ahead of time, its web content process already running, so opening a note
    /// with a page doesn't wait for one to start.
    private static var spare: NotePageSandbox?

    /// Compiles the rules and starts a spare sandbox. Called at launch and whenever the spare is taken.
    static func prewarm() {
        Task { @MainActor in
            guard spare == nil, let rules = try? await prepare(), spare == nil else { return }
            let s = NotePageSandbox(rules: rules)
            s.expected.append("about:blank")
            s.webView.loadHTMLString("<!doctype html><title></title>", baseURL: nil)
            spare = s
        }
    }

    /// How long after a spare is taken the next one starts. Starting one launches a web content
    /// process on the main thread (registering the Mac's fonts with it): about 18 ms, which landed
    /// in the open of the app note that took the spare, or of the note clicked next (2026-11-02).
    static let respareDelay: Duration = .seconds(2)

    private(set) static var respareTask: Task<Void, Never>?

    /// A spare starts only once navigation has been quiet for two seconds. Separate delayed
    /// tasks from earlier app opens otherwise launched WebKit during a later Back/Forward step.
    private static func scheduleSpare() {
        respareTask?.cancel()
        respareTask = Task { @MainActor in
            do { try await Task.sleep(for: respareDelay) } catch { return }
            respareTask = nil
            prewarm()
        }
    }

    /// At launch on iPhone: the rules compile now (off the main thread, in WebKit), and the spare
    /// web view starts once launch and navigation have been quiet for two seconds. Made at once, its
    /// web content process started on the main thread in the middle of the first frames.
    static func prewarmAfterLaunch() {
        Task { @MainActor in _ = try? await prepare() }
        scheduleSpare()
    }

    static func navigationOccurred() {
        if respareTask != nil { scheduleSpare() }
    }

    /// The spare sandbox if there is one, else a new one; another spare starts after navigation rests.
    static func make() async throws -> NotePageSandbox {
        defer { scheduleSpare() }
        if let s = spare { spare = nil; return s }
        return NotePageSandbox(rules: try await prepare())
    }

    /// Compiles the rule list once. Pages wait for it: none loads without it.
    static func prepare() async throws -> WKContentRuleList {
        if let compiled { return compiled }
        guard let list = try await WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "amber-note-page-v7", encodedContentRuleList: rules) else {
            throw NotePage.OpError("The app couldn't start.")
        }
        compiled = list
        return list
    }

    init(rules: WKContentRuleList) {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.defaultWebpagePreferences.allowsContentJavaScript = true
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.userContentController.add(rules)
        let scheme = FileScheme()
        config.setURLSchemeHandler(scheme, forURLScheme: "amber-file")
        config.setURLSchemeHandler(libraries, forURLScheme: "amber-lib")
        config.setURLSchemeHandler(app, forURLScheme: "amber-app")
        config.setURLSchemeHandler(scheme, forURLScheme: "pinto-file")
        config.setURLSchemeHandler(libraries, forURLScheme: "pinto-lib")
        config.setURLSchemeHandler(app, forURLScheme: "pinto-app")
        #if os(iOS)
        config.dataDetectorTypes = []
        config.allowsInlineMediaPlayback = false
        #endif
        webView = NotePageWebView(frame: .zero, configuration: config)
        super.init()
        scheme.owner = self
        // Through a weak proxy: the content controller keeps its handlers alive, and the sandbox
        // must go when its view does.
        let proxy = WeakHandler(self)
        config.userContentController.addScriptMessageHandler(proxy, contentWorld: .page, name: "amber")
        config.userContentController.add(proxy, contentWorld: .page, name: "amberReady")
        config.userContentController.addScriptMessageHandler(proxy, contentWorld: .page, name: "amberData")
        webView.navigationDelegate = self
        webView.uiDelegate = self
        #if os(iOS)
        webView.allowsLinkPreview = false
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        // An app scrolls up and down; a page a little too wide never pans sideways.
        webView.scrollView.alwaysBounceHorizontal = false
        webView.scrollView.showsHorizontalScrollIndicator = false
        webView.accessibilityIdentifier = "notePage.web"
        #else
        webView.setValue(false, forKey: "drawsBackground")
        webView.setAccessibilityIdentifier("notePage.web")
        #endif
    }

    /// A departed page must stop calling into the old SwiftUI state. These callbacks can hold
    /// the view's state, which in turn owns the sandbox.
    func disconnect() {
        webView.stopLoading()
        onReady = {}
        onFailure = { _ in }
        onFocus = { _ in }
        onEnded = {}
        onUpdate = { _ in }
        onData = { _ in throw NotePage.OpError("Not available.") }
        files = { _ in nil }
    }

    /// Shows `html` with `body` as its note. The document's own <!doctype> gives way to the policy.
    /// Libraries (amber-lib:): the bundled set, and the npm packages this page declared.
    private let libraries = LibraryScheme()
    /// The app's own files (amber-app:).
    private let app = AppScheme()

    /// The note's files the page may show (amber.files.url): nil for any other.
    var files: @MainActor (UUID) -> URL? = { _ in nil }

    /// Shown inside its parent note, smaller: the page gets the class amber-widget on <html>.
    var isWidget = false

    func load(html stored: String, body: String, data: NotePageData.Doc = NotePageData.empty(), restore: String? = nil) {
        let ucc = webView.configuration.userContentController
        ucc.removeAllUserScripts()
        // One file or a project; one that can't be shown (over the limits, uncompiled) shows nothing,
        // which reports it as failed, so the version before comes back.
        let project = NotePageProject.parse(stored) ?? NotePageProject(files: ["/index.html": ""])
        app.project = project
        let html = project.index
        libraries.allowed = Set(NotePageLibraries.declared(in: html).compactMap { if case .npm(let r) = $0 { r } else { nil } })
        ucc.addUserScript(WKUserScript(source: Self.bootstrap(data: NotePage.data(of: body), store: data, restore: restore, widget: isWidget),
                                       injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .page))
        expected.append(NotePageProject.base.absoluteString)
        webView.loadHTMLString(Self.sandboxed(html), baseURL: NotePageProject.base)
    }

    /// The note changed (the page's own edit, typing elsewhere, sync, Undo): the page re-renders.
    /// How much of the app's bottom edge Amber's own things cover (the receipt over an app on the
    /// Mac): --amber-inset-bottom, and the amber:insets event.
    func setInsets(bottom: CGFloat) {
        webView.callAsyncJavaScript("window.amber && window.amber._insets(bottom)", arguments: ["bottom": Double(bottom)], in: nil, in: .page) { _ in }
    }

    func push(body: String, data: NotePageData.Doc? = nil) {
        webView.callAsyncJavaScript("window.amber && window.amber._receive(note, data)", arguments: ["note": NotePage.data(of: body), "data": data ?? NSNull()], in: nil, in: .page) { _ in }
    }

    static func sandboxed(_ html: String) -> String {
        var rest = Substring(html)
        while let f = rest.first, f.isWhitespace || f == "\u{FEFF}" { rest = rest.dropFirst() }
        if rest.prefix(9).lowercased() == "<!doctype", let end = rest.firstIndex(of: ">") { rest = rest[rest.index(after: end)...] }
        return #"<!doctype html><meta http-equiv="Content-Security-Policy" content="\#(policy)"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">"#
            + NotePageTheme.links(for: html) + NotePageProject.importMap + NotePageLibraries.scriptTags(for: html) + rest
    }

    /// How the page is being used right now, for swapping in a new version: how long since you
    /// last touched it, whether a field has focus, and what's typed and where it's scrolled (JSON,
    /// for `load(restore:)`).
    func state() async -> (idle: Double, focused: Bool, snapshot: String?) {
        let r = try? await webView.callAsyncJavaScript("return window.amber && window.amber._state ? JSON.stringify(window.amber._state()) : null", arguments: [:], in: nil, contentWorld: .page)
        guard let json = r as? String, let d = try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any] else { return (.infinity, false, nil) }
        return ((d["idle"] as? Double) ?? .infinity, (d["focused"] as? Bool) ?? false, json)
    }

    /// No sound from apps in tests, captures and demos (`-muteAudio`; implied by -uitest and the
    /// unit test host): audio contexts stay suspended and media elements play muted.
    static let muted: Bool = {
        let args = ProcessInfo.processInfo.arguments
        return args.contains("-muteAudio") || args.contains("-uitest") || PaneApp.isUnitTestHost
    }()

    static let mute = """
    (() => {
      for (const name of ["AudioContext", "webkitAudioContext", "OfflineAudioContext"]) {
        const Base = window[name];
        if (!Base) continue;
        window[name] = class extends Base {
          constructor(...a) { super(...a); if (name !== "OfflineAudioContext") super.suspend().catch(() => {}); }
          resume() { return Promise.resolve(); }
        };
      }
      const play = HTMLMediaElement.prototype.play;
      HTMLMediaElement.prototype.play = function () { this.muted = true; this.volume = 0; return play.call(this); };
      try { Object.defineProperty(window, "speechSynthesis", { value: { speak() {}, cancel() {}, pause() {}, resume() {}, getVoices() { return []; } } }); } catch (e) {}
    })();

    """

    static func bootstrap(data: [String: Any], store: NotePageData.Doc = NotePageData.empty(), restore: String? = nil, widget: Bool = false) -> String {
        let libGlobals = (try? JSONSerialization.data(withJSONObject: Dictionary(NotePageLibraries.bundled.map { ($0.name, $0.global) }, uniquingKeysWith: { a, _ in a })))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let libRequires = (try? JSONSerialization.data(withJSONObject: Dictionary(NotePageLibraries.bundled.map { ($0.name, $0.requires ?? []) }, uniquingKeysWith: { a, _ in a })))
            .flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let json = (try? JSONSerialization.data(withJSONObject: data)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        let storeJSON = String(data: NotePageData.encode(store), encoding: .utf8) ?? "{}"
        return (muted ? mute : "") + """
        (() => {
          const listeners = [];
          // Load errors, and whether anything showed, go to the app once the first frame is drawn.
          const errors = [];
          const failed = (e) => errors.push(String((e && e.message) || e));
          const gone = (what) => () => Promise.resolve({ ok: false, error: what + " available in apps yet." });
          const amber = {
            note: \(json),
            update(op) {
              if (batching) { batching.notes.push(...(Array.isArray(op) ? op : [op])); return Promise.resolve({ ok: true }); }
              return window.webkit.messageHandlers.amber.postMessage(op).catch((e) => ({ ok: false, error: String((e && e.message) || e) }));
            },
            // The line under the title in the note list and search ("3 of 4 habits today").
            setSummary(text) { return post({ op: "note.summary", text: String(text == null ? "" : text) }); },
            // Calls fn now and on every change; returns a function that stops it.
            onChange(fn) {
              listeners.push(fn);
              try { fn(amber.note, amber.data); } catch (e) { failed(e); console.error(e); }
              return () => { const i = listeners.indexOf(fn); if (i >= 0) listeners.splice(i, 1); };
            },
            // The page's own data: never in the note's text.
            data: \(storeJSON),
            setData(patch) { return ask({ op: "store.patch", patch }); },
            store: {
              get: (key) => Promise.resolve(amber.data.values[key]),
              set: (key, value) => ask({ op: "store.set", key, value: value === undefined ? null : value }),
              collection(name) {
                const list = () => (amber.data.collections[name] || []).slice();
                return {
                  list: () => Promise.resolve(list()),
                  query: (fn) => Promise.resolve(list().filter(fn)),
                  get: (id) => Promise.resolve(list().find((r) => r.id === id)),
                  add: (fields) => ask({ op: "collection.add", name, fields }),
                  update: (id, patch) => ask({ op: "collection.update", name, id, patch }),
                  remove: (id) => ask({ op: "collection.remove", name, id }),
                };
              },
              subscribe(fn) { amber.onChange((note, data) => fn(data)); },
            },
            // Files (photos, recordings, PDFs) in the encrypted file storage; records keep the ref.
            files: {
              save: (file) => ask({ op: "file.save", ...file }),
              read: (ref) => ask({ op: "file.read", id: (ref && ref.$file) || ref }),
              // An address for <img>, <audio> or <video> right away (no data: URL in the data):
              // only for files this note or its app's data refer to. width: a smaller picture.
              url: (ref, o) => "pinto-file:///" + ((ref && ref.$file) || ref) + (o && o.width ? "?w=" + Math.round(o.width) : ""),
            },
            // The device: a link (asked about first), the share sheet, and pickers for photos and
            // files. What apps could once also use answers that it isn't available, by name, so an
            // app written for it gets a reason and not an exception.
            device: {
              openURL: (url) => ask({ op: "device.openURL", url }),
              // An export through the share sheet (iPhone) or a Save panel (Mac): { name, type, text | base64 }.
              share: (o) => ask({ op: "device.share", ...(o || {}) }),
              photos: { pick: (o) => ask({ op: "device.photos.pick", ...(o || {}) }) },
              files: { pick: () => ask({ op: "device.files.pick" }) },
              reminders: { create: gone("Reminders aren't"), complete: gone("Reminders aren't"), delete: gone("Reminders aren't") },
              calendar: { today: gone("The calendar isn't") },
              notify: Object.assign(gone("Notifications aren't"), { cancel: gone("Notifications aren't") }),
              camera: { take: gone("The camera isn't") },
              contacts: { pick: gone("Contacts aren't") },
              location: { once: gone("Location isn't") },
              maps: { open: gone("Maps isn't"), snapshot: gone("Maps isn't") },
              weather: { current: gone("Weather isn't") },
            },
            ai: {
              available: () => Promise.resolve({ ok: true, available: false, reason: "on-device AI isn't available in apps yet" }),
              respond: gone("On-device AI isn't"),
            },
            // Apps written for the old proxy (amber.fetch, before 2026-11-14) keep working: the same
            // answer, from the web's own fetch. A key named in the options isn't added any more.
            fetch: async (url, o) => {
              try {
                const r = await fetch(url, { method: (o && o.method) || "GET", headers: (o && o.headers) || {}, body: o && o.body });
                const type = r.headers.get("content-type") || "";
                const bytes = new Uint8Array(await r.arrayBuffer());
                let body, base64 = false;
                try { body = new TextDecoder("utf-8", { fatal: true }).decode(bytes); }
                catch (e) { let s = ""; for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode.apply(null, bytes.subarray(i, i + 0x8000)); body = btoa(s); base64 = true; }
                return Object.assign({ ok: true, status: r.status, contentType: type, body }, base64 ? { base64 } : {});
              } catch (e) { return { ok: false, error: String((e && e.message) || e) }; }
            },
          };
          // A write's reply carries the new data, so it's there as soon as the promise resolves.
          // A change's reply carries the new data: it's there when the promise resolves, and the
          // app's listeners hear of it at once (the host's own push follows).
          // _user: made within 5 s of a touch or key (the app shows "Changed · Undo" only for those;
          // an app saving on its own, like importing on first run, is quiet).
          const post = (msg) => window.webkit.messageHandlers.amberData.postMessage(Object.assign({}, msg, { _user: Date.now() - touched < 5000 }))
            .then((r) => {
              if (r && r.data) {
                amber.data = r.data;
                for (const fn of listeners) { try { fn(amber.note, amber.data); } catch (e) { console.error(e); } }
              }
              if (r) delete r.data;
              return r;
            })
            .catch((e) => ({ ok: false, error: String((e && e.message) || e) }));
          // Inside amber.batch(), data changes and note edits are collected and sent as one each.
          let batching = null;
          const ask = (msg) => (batching && /^(store|collection)\\./.test(msg.op)) ? (batching.data.push(msg), Promise.resolve({ ok: true })) : post(msg);
          amber.batch = async (fn) => {
            if (batching) return fn();
            batching = { notes: [], data: [] };
            let b;
            try { await fn(); } finally { b = batching; batching = null; }
            const results = [];
            if (b.data.length) results.push(await post(b.data.length === 1 ? b.data[0] : { op: "batch", ops: b.data }));
            if (b.notes.length) results.push(await amber.update(b.notes.length === 1 ? b.notes[0] : b.notes));
            return results.find((r) => r && r.ok === false) || { ok: true };
          };
          // localStorage is the app's own data (values.localStorage): synced, encrypted, versioned,
          // so code written for the web keeps its state across devices. sessionStorage lasts while the
          // app is open. IndexedDB isn't available: libraries fall back to localStorage.
          const storage = (persist) => {
            let map = Object.assign({}, persist ? ((amber.data.values || {}).localStorage || {}) : {});
            let timer = null;
            const flush = () => { timer = null; post({ op: "store.set", key: "localStorage", value: map }); };
            const changed = () => { if (!persist) return; clearTimeout(timer); timer = setTimeout(flush, 250); };
            if (persist) {
              addEventListener("pagehide", () => { if (timer) { clearTimeout(timer); flush(); } });
              // A change from elsewhere (an AI, another device): the new values, and a "storage"
              // event per key, as the web does for other tabs.
              listeners.push((note, data) => {
                if (timer || !data || !data.values) return;
                const next = Object.assign({}, data.values.localStorage || {});
                const keys = new Set([...Object.keys(map), ...Object.keys(next)]);
                const old = map;
                map = next;
                for (const key of keys) {
                  if (old[key] === next[key]) continue;
                  try { dispatchEvent(new StorageEvent("storage", { key, oldValue: old[key] ?? null, newValue: next[key] ?? null, url: location.href })); } catch (e) {}
                }
              });
            }
            const api = {
              getItem: (k) => Object.prototype.hasOwnProperty.call(map, k) ? map[k] : null,
              setItem: (k, v) => { map[String(k)] = String(v); changed(); },
              removeItem: (k) => { delete map[String(k)]; changed(); },
              clear: () => { map = {}; changed(); },
              key: (i) => Object.keys(map)[i] ?? null,
              get length() { return Object.keys(map).length; },
            };
            return new Proxy(api, {
              get: (t, k) => k in t ? t[k] : api.getItem(k),
              set: (t, k, v) => { api.setItem(k, v); return true; },
              deleteProperty: (t, k) => { api.removeItem(k); return true; },
              has: (t, k) => k in t || Object.prototype.hasOwnProperty.call(map, k),
              ownKeys: () => Object.keys(map),
              getOwnPropertyDescriptor: (t, k) => Object.prototype.hasOwnProperty.call(map, k) ? { value: map[k], enumerable: true, configurable: true, writable: true } : undefined,
            });
          };
          for (const [name, value] of [["localStorage", storage(true)], ["sessionStorage", storage(false)], ["indexedDB", undefined]]) {
            try { Object.defineProperty(window, name, { value, configurable: true, writable: false }); } catch (e) {}
          }
          Object.defineProperty(amber, "_receive", { value(note, data) {
            amber.note = note;
            if (data) amber.data = data;
            for (const fn of listeners) { try { fn(note, amber.data); } catch (e) { console.error(e); } }
          } });
          // Libraries: amber.lib("chart") loads a bundled one (declared ones are already there).
          const libGlobals = \(libGlobals);
          const libRequires = \(libRequires);
          amber.lib = async (name) => {
            const g = libGlobals[name];
            if (g && window[g]) return window[g];
            for (const r of libRequires[name] || []) await amber.lib(r);
            return new Promise((ok, no) => {
              const s = document.createElement("script");
              s.src = "pinto-lib:///" + name;
              s.onload = () => ok(g ? window[g] : true);
              s.onerror = () => no(new Error("No library " + name + ". Bundled: " + Object.keys(libGlobals).join(", ")));
              document.head.appendChild(s);
            });
          };
          // Where the app is: full screen, or a widget in its parent note; its real size.
          Object.defineProperty(amber, "context", { get() { return { embedded: \(widget ? "true" : "false"), width: window.innerWidth, height: window.innerHeight }; } });
          const markContext = () => { if (document.documentElement) document.documentElement.dataset.amberContext = document.documentElement.dataset.pintoContext = \(widget ? "\"widget\"" : "\"full\""); };
          markContext();
          addEventListener("DOMContentLoaded", markContext);
          // Which field has focus, for the app: nothing of its own is drawn over a field you're typing in.
          const isField = (e) => !!e && (e.tagName === "TEXTAREA" || e.tagName === "SELECT" || e.isContentEditable ||
            (e.tagName === "INPUT" && !/^(checkbox|radio|button|submit|reset|range|color|file|image)$/i.test(e.type)));
          let lastFocus = false;
          const sendFocus = () => { const f = isField(document.activeElement); if (f === lastFocus) return; lastFocus = f;
            try { window.webkit.messageHandlers.amberReady.postMessage({ focus: f }); } catch (e) {} };
          addEventListener("focusin", sendFocus, true);
          addEventListener("focusout", () => setTimeout(sendFocus, 0), true);
          // What Amber's own things cover at the bottom edge, as a variable in the tokens' layer (so the
          // app can still override it) and an event.
          const insetSheet = new CSSStyleSheet();
          document.adoptedStyleSheets = [...document.adoptedStyleSheets, insetSheet];
          let insetBottom = 0;
          Object.defineProperty(amber, "insets", { get() { return { bottom: insetBottom }; } });
          Object.defineProperty(amber, "_insets", { value(bottom) {
            insetBottom = bottom;
            insetSheet.replaceSync("@layer amber-tokens { :root { --amber-inset-bottom: " + bottom + "px; } }");
            dispatchEvent(new CustomEvent("amber:insets", { detail: { bottom } }));
            dispatchEvent(new CustomEvent("pinto:insets", { detail: { bottom } }));
          } });
          // window.pinto is the name apps are told to use (2026-11-14); window.amber stays for older apps.
          window.amber = window.pinto = amber;
          // Links to the person's notes and apps: <a href="pinto:Work/Acme">, pinto:Acme#Agenda,
          // pinto:Work/Habits.app. Pinto Notes opens them like a [[link]] in a note (Back comes back
          // here), and only when tapped. Every other link stays as it was (device.openURL asks).
          amber.open = (href) => post({ op: "note.open", href: /^pinto:/i.test(String(href).trim()) ? String(href).trim() : "pinto:" + String(href).trim() });
          addEventListener("click", (e) => {
            const a = e.target && e.target.closest ? e.target.closest("a[href]") : null;
            const href = a ? (a.getAttribute("href") || "").trim() : "";
            if (!/^pinto:/i.test(href)) return;
            e.preventDefault();
            amber.open(href);
          }, true);
          // For swapping in a new version while you use it: when you last touched the page, what's
          // in its fields and where it's scrolled; and putting that back into the new version.
          let touched = 0;
          for (const t of ["pointerdown", "keydown", "input", "wheel", "touchstart"]) addEventListener(t, () => { touched = Date.now(); }, true);
          const fields = () => [...document.querySelectorAll("input, textarea, select")].filter((e) => (e.id || e.name) && e.type !== "file" && e.type !== "password")
            .map((e) => ({ key: e.id ? "#" + e.id : "@" + e.name, value: e.value, checked: e.checked, focused: e === document.activeElement }));
          Object.defineProperty(amber, "_state", { value() {
            const a = document.activeElement;
            const focused = !!a && a !== document.body && a.matches("input, textarea, select, [contenteditable]");
            return { idle: touched ? Date.now() - touched : 1e9, focused, scrollY: window.scrollY, fields: fields() };
          } });
          const restore = \(restore ?? "null");
          let restored = false;
          const put = () => {
            if (restored) return;
            restored = true;
            for (const f of restore.fields || []) {
              const el = f.key[0] === "#" ? document.getElementById(f.key.slice(1)) : document.querySelector(`[name="${CSS.escape(f.key.slice(1))}"]`);
              if (!el) continue;
              if (el.type === "checkbox" || el.type === "radio") el.checked = f.checked; else el.value = f.value;
              if (f.focused) {
                el.focus({ preventScroll: true });
                try { el.setSelectionRange(el.value.length, el.value.length); } catch (e) {}
              }
            }
            window.scrollTo(0, restore.scrollY || 0);
          };
          // After the page's first render; a hidden view may not draw a frame, so a timer stands in.
          if (restore) addEventListener("load", () => { requestAnimationFrame(put); setTimeout(put, 60); });
          // Width classes on <html>, kept current as the window resizes: narrow under 600 px,
          // medium to 900, wide from 900.
          const sized = () => {
            if (!document.documentElement) return;
            const w = window.innerWidth, c = document.documentElement.classList;
            for (const p of ["amber", "pinto"]) {
              c.toggle(p + "-widget", \(widget ? "true" : "false"));
              c.toggle(p + "-narrow", w < 600); c.toggle(p + "-medium", w >= 600 && w < 900); c.toggle(p + "-wide", w >= 900);
            }
          };
          sized();
          addEventListener("resize", sized);
          addEventListener("DOMContentLoaded", sized);
          addEventListener("error", (e) => failed(e.message || e));
          addEventListener("unhandledrejection", (e) => failed(e.reason));
          // After the first frame; a hidden view may never draw one, so a timer stands in.
          let told = false;
          const tell = () => {
            if (told) return;
            told = true;
            const b = document.body;
            const empty = !b || ![...b.querySelectorAll("*")].some((el) => el.tagName !== "SCRIPT" && el.tagName !== "STYLE" && el.getClientRects().length && (el.textContent.trim() || ["SVG", "IMG", "CANVAS", "INPUT", "BUTTON"].includes(el.tagName.toUpperCase())));
            try { window.webkit.messageHandlers.amberReady.postMessage({ errors: errors.slice(0, 5), empty }); } catch (e) {}
          };
          addEventListener("load", () => {
            requestAnimationFrame(() => requestAnimationFrame(tell));
            setTimeout(tell, 1000);
          });
        })();
        """
    }

    // MARK: The bridge

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void) {
        if message.name == "amberData" {
            // As JSON into the task: the message's own objects can't cross into it.
            let json = try? JSONSerialization.data(withJSONObject: message.body)
            Task { @MainActor in
                do {
                    let body: Any = json.flatMap { try? JSONSerialization.jsonObject(with: $0) } ?? [String: Any]()
                    var reply = try await onData(body)
                    reply["ok"] = true
                    replyHandler(reply, nil)
                } catch {
                    replyHandler(["ok": false, "error": (error as? LocalizedError)?.errorDescription ?? error.localizedDescription], nil)
                }
            }
            return
        }
        do {
            try onUpdate(try NotePage.Op(message.body))
            replyHandler(["ok": true], nil)
        } catch {
            replyHandler(["ok": false, "error": (error as? LocalizedError)?.errorDescription ?? "That didn't work."], nil)
        }
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == "amberReady" else { return }
        let m = message.body as? [String: Any]
        if let focus = m?["focus"] as? Bool { onFocus(focus); return }
        let errors = (m?["errors"] as? [String]) ?? []
        if (m?["empty"] as? Bool) == true || !errors.isEmpty {
            onFailure(errors.isEmpty ? ["The page drew nothing."] : errors)
        } else {
            onReady()
        }
    }

    // MARK: Nowhere to go

    /// The documents this sandbox was asked to show and hasn't been asked about yet, oldest first:
    /// the blank one a spare starts with, then the app. One flag wasn't enough: a spare taken while
    /// its blank document was still loading spent the flag on that, and the app's own document was
    /// then refused as a navigation, so the note stayed blank.
    fileprivate var expected: [String] = []

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        // Only the documents the app itself loaded here. Links, forms, reloads and redirects stay put.
        let url = action.request.url?.absoluteString ?? ""
        if action.targetFrame?.isMainFrame == true, let i = expected.firstIndex(of: url) {
            // The app's document is the last one a sandbox shows: nothing is expected after it.
            if url == NotePageProject.base.absoluteString { expected.removeAll() } else { expected.remove(at: i) }
            return .allow
        }
        blocked.append("navigation \(url)")
        return .cancel
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { onEnded() }

    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        blocked.append("window \(action.request.url?.absoluteString ?? "")")
        return nil
    }

    func webView(_ webView: WKWebView, runJavaScriptAlertPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async {}
    func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String, initiatedByFrame frame: WKFrameInfo) async -> Bool { false }
}

/// A note's page on screen. Rebuilt when the page changes; the note's text goes in as it changes.
/// While the page loads, the picture of it from last time shows in its place.
/// The app's web view. On the Mac, a web project's folder dropped on the app replaces it, as on the
/// note's text; any other drop is the page's, as on any web page.
final class NotePageWebView: WKWebView {
    var onAppFolder: ((URL) -> Bool)?

    #if os(iOS)
    private let dragsStayInApp = DragsStayInApp()

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if dragsStayInApp.view == nil { addGestureRecognizer(dragsStayInApp) }
    }
    #endif

    #if os(macOS)
    private func appFolder(_ info: NSDraggingInfo) -> URL? {
        guard onAppFolder != nil else { return nil }
        let urls = (info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL]) ?? []
        return NotePageProject.appFolder(in: urls)
    }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        appFolder(sender) != nil ? .copy : super.draggingEntered(sender)
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        appFolder(sender) != nil ? .copy : super.draggingUpdated(sender)
    }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        appFolder(sender) != nil || super.prepareForDragOperation(sender)
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        if let folder = appFolder(sender), let take = onAppFolder { return take(folder) }
        return super.performDragOperation(sender)
    }
    #endif
}

struct NotePageView: View {
    let noteID: UUID
    let html: String
    let text: String
    /// Pictures of a widget and of the full screen are kept apart (they're laid out differently).
    var snapshotVariant = "full"
    /// A widget doesn't scroll inside: the parent note does.
    var scrolls = true
    let onUpdate: (NotePage.Op) throws -> Void
    /// The page threw while loading or drew nothing.
    var onFailure: ([String]) -> Void = { _ in }
    var onData: @MainActor (Any) async throws -> [String: Any] = { _ in throw NotePage.OpError("Not available.") }
    /// The note's files the app may show (amber.files.url).
    var files: @MainActor (UUID) -> URL? = { _ in nil }
    /// A field in the app has focus, or not.
    var onFocus: (Bool) -> Void = { _ in }
    /// A web project's folder dropped on the app (Mac): nil where a drop can't replace it.
    var onAppFolder: ((URL) -> Bool)?
    /// What Amber's own things cover at the bottom of the app (see NotePageSandbox.setInsets).
    var insetBottom: CGFloat = 0
    /// A preview's own data (the template library), in place of the note's stored data. It keeps
    /// no picture of itself.
    var preview: NotePageData.Doc?
    /// The page has drawn and takes clicks (the template library hides its picture of it then).
    var onReady: () -> Void = {}
    /// The page's zoom: under 1 lays it out wider than the view and draws it smaller (the template
    /// library keeps an app at one width on both of its stages, the width its picture has).
    var zoom: CGFloat = 1
    @State private var sandbox: NotePageSandbox?
    @State private var failed: String?
    @State private var ready = false
    @State private var snapshotTask: Task<Void, Never>?
    /// Starts the page while the view is in a window and ends it when the view leaves one.
    @State private var life = NotePageLife()
    /// Changes on every leave, so the view is drawn again and hands `life` its actions.
    @State private var left = 0
    /// The version on screen, and a newer one waiting while you use this one.
    @State private var shown: String?
    @State private var pending: String?
    /// What was typed and where it was scrolled, for the version swapped in.
    @State private var carry: String?
    @Environment(\.colorScheme) private var scheme

    private var current: String { shown ?? html }

    var body: some View {
        ZStack(alignment: .top) {
            if !ready, let shot = NotePageSnapshots.shared.image(noteID, html: current, dark: scheme == .dark, variant: snapshotVariant) {
                snapshot(shot)
                    .onAppear { NotePageTiming.shown(noteID, "snapshot") }
            }
            if let sandbox {
                // A new version comes in a new web view: the host is rebuilt for it.
                WebViewHost(view: sandbox.webView)
                    .id(ObjectIdentifier(sandbox))
                    .opacity(ready ? 1 : 0)
            } else if let failed {
                ContentUnavailableView("Can't open this app", systemImage: "exclamationmark.triangle", description: Text(failed))
            }
            if pending != nil { updateBar.transition(.move(edge: .top).combined(with: .opacity)) }
        }
        .onAppear { if shown == nil { shown = html } }
        .onChange(of: html) { _, now in Task { await arrived(now) } }
        .task(id: pending) { await waitForIdle() }
        // The page runs while this view is in a window, not between SwiftUI's appear and disappear:
        // on iPhone, a note opened again after Back got a disappear with no appear after it while it
        // stayed on screen, which left only the picture of the app, and a picture takes no touch.
        .background(PageWindowProbe(life: life, visit: left, start: { start() }, left: {
            snapshotTask?.cancel()
            snapshotTask = nil
            sandbox = nil
            ready = false
            left += 1
        }))
        .onChange(of: current) { _, _ in if life.inWindow { start() } }
        .onChange(of: text) { _, now in sandbox?.push(body: now, data: preview ?? NotePageDataStore.shared.doc(noteID)) }
        .onChange(of: insetBottom) { _, now in sandbox?.setInsets(bottom: now) }
        .onChange(of: zoom) { _, now in sandbox?.webView.pageZoom = now }
        .onChange(of: ready) { _, now in if now, insetBottom > 0 { sandbox?.setInsets(bottom: insetBottom) } }
        .onChange(of: NotePageDataStore.shared.docs[noteID]) { _, _ in if preview == nil { sandbox?.push(body: text, data: NotePageDataStore.shared.doc(noteID)) } }
    }

    /// Loads the version on screen in a new web view, which replaces the one before once loaded.
    private func start() {
        life.opening?.cancel()
        life.opening = Task { await open() }
    }

    private func open() async {
        let html = current
        let restore = carry
        carry = nil
        do {
            let s = try await NotePageSandbox.make()
            guard !Task.isCancelled else { s.disconnect(); return }
            #if os(iOS)
            s.webView.scrollView.isScrollEnabled = scrolls
            #endif
            s.onUpdate = onUpdate
            s.isWidget = snapshotVariant == "widget"
            if zoom != 1 { s.webView.pageZoom = zoom }
            ready = false
            s.onReady = { [weak s, noteID, html, scheme, snapshotVariant] in
                guard let s else { return }
                s.onReady = {}
                NotePageTiming.shown(noteID, "interactive")
                withAnimation(.easeOut(duration: 0.15)) { ready = true }
                onReady()
                NotePageLive.register(s.webView, noteID)
                // The picture for next time, once the page has settled.
                snapshotTask?.cancel()
                if preview == nil {
                    snapshotTask = Task { @MainActor [weak s] in
                        do { try await Task.sleep(for: .milliseconds(400)) } catch { return }
                        guard let s else { return }
                        NotePageSnapshots.shared.take(s.webView, noteID, html: html, dark: scheme == .dark, variant: snapshotVariant)
                    }
                }
            }
            s.onFailure = onFailure
            s.onFocus = onFocus
            s.onEnded = { start() }
            (s.webView as? NotePageWebView)?.onAppFolder = onAppFolder
            s.onData = onData
            s.files = files
            s.load(html: html, body: text, data: preview ?? NotePageDataStore.shared.doc(noteID), restore: restore)
            sandbox?.disconnect()
            sandbox = s
            life.sandbox = s
            // An app that hasn't drawn after 8 seconds didn't open (a module that never loads, an
            // endless loop): the same as a script error.
            if snapshotVariant == "full" {
                let loaded = html
                // Leaving or swapping versions cancels this task and its
                // timeout, rather than keeping the departed web view alive for eight seconds.
                do { try await Task.sleep(for: .seconds(8)) } catch { return }
                if sandbox === s, !ready, current == loaded { onFailure(["It didn't open within 8 seconds."]) }
            }
        } catch {
            failed = error.localizedDescription
        }
    }

    /// "Claude updated this app · Switch", while you're in the middle of something.
    /// A solid capsule floating over the app, the same character in both themes: dark ink with white
    /// text in light mode, a raised dark grey with light text in dark mode, the amber Switch on both.
    /// Every pair is 4.5:1 or better (white on ink 16.4, amber on ink 8.5; cream on #3A3734 10.4,
    /// amber on #3A3734 6.1).
    private var updateBar: some View {
        let by = NotePageStore.shared[noteID]?.by ?? "Your AI"
        let text = Color(light: .white, dark: Color(red: 0xF6 / 255, green: 0xEF / 255, blue: 0xE7 / 255))
        let accent = Color(red: 0xF4 / 255, green: 0xAD / 255, blue: 0x33 / 255)
        // Dark ink in light mode; in dark mode a raised dark grey, lighter than the ground, never cream.
        let fill = Color(light: Color(red: 0x2A / 255, green: 0x1D / 255, blue: 0x10 / 255), dark: Color(red: 0x3A / 255, green: 0x37 / 255, blue: 0x34 / 255))
        return HStack(spacing: 10) {
            Image(systemName: "sparkles").foregroundStyle(accent)
            Text(by == AIGlyph.page ? "This app was updated" : "\(by) updated this app")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(text)
                .lineLimit(1)
            Spacer(minLength: 8)
            Button("Switch") { Task { await swap() } }
                .buttonStyle(.hoverText)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(accent)
                .padding(.horizontal, 6)
                .frame(maxHeight: .infinity)
                .contentShape(.rect)
                .accessibilityIdentifier("app.switch")
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
        .background(fill, in: .capsule)
        .shadow(color: .black.opacity(0.18), radius: 10, y: 3)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .accessibilityElement(children: .contain)
    }

    /// A new version arrived. In the middle of something (touched in the last 5 seconds, or a field
    /// has focus), it waits behind the bar; otherwise it comes in now, keeping what's typed and the
    /// scroll position.
    private func arrived(_ new: String) async {
        guard new != current else { pending = nil; return }
        guard let s = sandbox, ready else { shown = new; return }
        let now = await s.state()
        if now.focused || now.idle < 5000 {
            withAnimation(.smooth(duration: 0.25)) { pending = new }
        } else {
            carry = now.snapshot
            shown = new
        }
    }

    private func swap() async {
        guard let new = pending else { return }
        carry = await sandbox?.state().snapshot
        withAnimation(.smooth(duration: 0.25)) { pending = nil }
        shown = new
    }

    /// Swaps on its own once you've left the app alone for 10 seconds.
    private func waitForIdle() async {
        while pending != nil, !Task.isCancelled {
            try? await Task.sleep(for: .seconds(1))
            guard let s = sandbox else { continue }
            let now = await s.state()
            if !now.focused, now.idle >= 10_000 { await swap(); return }
        }
    }

    @ViewBuilder
    private func snapshot(_ image: PImage) -> some View {
        #if os(iOS)
        Image(uiImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, alignment: .top).allowsHitTesting(false)
        #else
        Image(nsImage: image).resizable().scaledToFit().frame(maxWidth: .infinity, alignment: .top).allowsHitTesting(false)
        #endif
    }
}

/// Each app on screen now, for a picture of it as it is (Share as Picture). The snapshots below
/// can be days old: they exist to cover a page while it loads.
@MainActor
enum NotePageLive {
    private final class Box { weak var view: WKWebView?; init(_ view: WKWebView) { self.view = view } }
    private static var views: [UUID: Box] = [:]

    static func register(_ view: WKWebView, _ id: UUID) {
        views = views.filter { $0.value.view != nil }
        views[id] = Box(view)
    }

    /// The app's view while it's in a window (to give it the keys, or to know it has drawn).
    static func view(_ id: UUID) -> WKWebView? {
        guard let web = views[id]?.view, web.window != nil else { return nil }
        return web
    }

    /// The app as it is, light or dark. The page follows the view's appearance, so it's set for a
    /// moment if it differs. Nil when the app isn't on screen, or doesn't answer in time.
    static func snapshot(_ id: UUID, dark: Bool) async -> CGImage? {
        guard let web = views[id]?.view, web.window != nil else { return nil }
        #if os(iOS)
        let before = web.overrideUserInterfaceStyle
        let want: UIUserInterfaceStyle = dark ? .dark : .light
        let changes = web.traitCollection.userInterfaceStyle != want
        if changes { web.overrideUserInterfaceStyle = want }
        defer { if changes { web.overrideUserInterfaceStyle = before } }
        #else
        let before = web.appearance
        let changes = (web.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua) != dark
        if changes { web.appearance = NSAppearance(named: dark ? .darkAqua : .aqua) }
        defer { if changes { web.appearance = before } }
        #endif
        // Time for the page to draw itself again.
        if changes { try? await Task.sleep(for: .milliseconds(250)) }
        return await shot(web)
    }

    private static func shot(_ web: WKWebView) async -> CGImage? {
        await withCheckedContinuation { (done: CheckedContinuation<CGImage?, Never>) in
            var answered = false
            func answer(_ image: CGImage?) {
                guard !answered else { return }
                answered = true
                done.resume(returning: image)
            }
            let config = WKSnapshotConfiguration()
            config.afterScreenUpdates = true
            web.takeSnapshot(with: config) { image, _ in
                #if os(iOS)
                MainActor.assumeIsolated { answer(image?.cgImage) }
                #else
                MainActor.assumeIsolated { answer(image?.cgImage(forProposedRect: nil, context: nil, hints: nil)) }
                #endif
            }
            // The sheet doesn't wait on a page that's stuck.
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                answer(nil)
            }
        }
    }

    /// Pictures of the apps embedded in `text`: live where they're on screen, else the last one kept
    /// (which may be behind the app's data). An app with neither shows as its name.
    static func embedded(in text: String, dark: Bool) async -> [UUID: CGImage] {
        var out: [UUID: CGImage] = [:]
        for embed in LineEmbed.find(in: text) {
            guard case .note(let id, _) = embed.kind else { continue }
            if let live = await snapshot(id, dark: dark) {
                out[id] = live
            } else if let page = NotePageStore.shared[id], NotePageSnapshots.shared.has(id, html: page.html, dark: dark, variant: "widget"),
                      let kept = NotePageSnapshots.shared.image(id, html: page.html, dark: dark, variant: "widget") {
                #if os(iOS)
                out[id] = kept.cgImage
                #else
                out[id] = kept.cgImage(forProposedRect: nil, context: nil, hints: nil)
                #endif
            }
        }
        return out
    }
}

/// The last picture of each note's page, per appearance, kept in memory and in Caches. Shown only
/// for the same page; the note's data may have moved on, and the live page replaces it at once.
@MainActor
final class NotePageSnapshots {
    static let shared = NotePageSnapshots()
    private var images: [String: PImage] = [:]
    /// The newest picture per note and appearance, shown while a new page loads in its place.
    private var latest: [String: PImage] = [:]
    private let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0].appending(path: "note-page-snapshots", directoryHint: .isDirectory)

    private func key(_ id: UUID, _ html: String, _ dark: Bool, _ variant: String) -> String {
        "\(id.uuidString)-\(E2EE.sha256Hex(html).prefix(16))-\(dark ? "d" : "l")-\(variant)"
    }

    func image(_ id: UUID, html: String, dark: Bool, variant: String = "full") -> PImage? {
        let k = key(id, html, dark, variant)
        if let i = images[k] { return i }
        guard let data = try? Data(contentsOf: dir.appending(path: k + ".png")), let i = PImage(data: data) else {
            return latest["\(id.uuidString)-\(dark)-\(variant)"]
        }
        images[k] = i
        return i
    }

    /// Pictures taken (for tests).
    private(set) var taken = 0
    /// Pictures being taken: asked twice before the first is in, the page is taken once.
    private var taking: Set<String> = []

    /// Whether there is a picture of this very page already, in memory or on disk.
    func has(_ id: UUID, html: String, dark: Bool, variant: String = "full") -> Bool {
        let k = key(id, html, dark, variant)
        return images[k] != nil || taking.contains(k) || FileManager.default.fileExists(atPath: dir.appending(path: k + ".png").path)
    }

    /// Takes the page's picture, unless this very page has one. The PNG is made and written off the
    /// main thread: on it, every open of an app note made a full-size PNG 400 ms after the page was
    /// ready, in the middle of the next click (2026-11-02).
    func take(_ web: WKWebView, _ id: UUID, html: String, dark: Bool, variant: String = "full") {
        let k = key(id, html, dark, variant)
        guard !has(id, html: html, dark: dark, variant: variant) else { return }
        taken += 1
        taking.insert(k)
        let config = WKSnapshotConfiguration()
        config.afterScreenUpdates = false
        web.takeSnapshot(with: config) { [weak self] image, _ in
            guard let self else { return }
            Task { @MainActor in
                self.taking.remove(k)
                guard let image else { return }
                self.images[k] = image
                self.latest["\(id.uuidString)-\(dark)-\(variant)"] = image
                #if os(iOS)
                nonisolated(unsafe) let picture = image
                #else
                guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return }
                nonisolated(unsafe) let picture = cg
                #endif
                let file = self.dir.appending(path: k + ".png"), dir = self.dir
                Task.detached(priority: .utility) {
                    #if os(iOS)
                    let png = picture.pngData()
                    #else
                    let png = NSBitmapImageRep(cgImage: picture).representation(using: .png, properties: [:])
                    #endif
                    guard let png else { return }
                    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                    try? png.write(to: file, options: .atomic)
                }
            }
        }
    }
}

/// Amber Notes' look, as CSS variables every page gets (see the set_note_page description).
enum NotePageTheme {
    #if os(iOS)
    static let surface = (0xF4F1EE, 0x1C1B1A), fill = (0xEBE6E1, 0x2C2A28), radius = (14, 10), size = 17
    #else
    static let surface = (0xF4F1EE, 0x2A2927), fill = (0xEBE6E1, 0x34322F), radius = (10, 6), size = 14
    #endif

    /// Text size: on iPhone the reader's Dynamic Type size (so rem follows it too); on the Mac 14 px.
    #if os(iOS)
    static let rootFont = "-apple-system-body"
    #else
    static let rootFont = "14px/1.35 -apple-system, system-ui, sans-serif"
    #endif

    /// The stylesheets an app starts with, before its own: amber-tokens.css always, and amber-base.css
    /// unless the app says <meta name="amber-base" content="none">.
    static func links(for html: String) -> String {
        let none = html.range(of: #"<meta[^>]*name=["']amber-base["'][^>]*content=["']none["']"#, options: [.regularExpression, .caseInsensitive]) != nil
        return #"<link rel="stylesheet" href="amber-lib:///amber-tokens.css">"# + (none ? "" : #"<link rel="stylesheet" href="amber-lib:///amber-base.css">"#)
    }

    /// amber-base.css as shipped (Pane/Resources/AppLibraries; page.ts has the same text for the AI).
    static let base: String = Bundle.main.url(forResource: "amber-base", withExtension: "css").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""

    /// amber-tokens.css: the --amber-* variables for this device, light and dark, and each again as
    /// --pinto-* (the name apps are told to use, 2026-11-14), following its amber one so an older
    /// app that sets an --amber-* variable still changes both.
    static let tokens: String = {
        func hex(_ c: PColor, dark: Bool) -> String {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            #if os(iOS)
            c.resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)).getRed(&r, green: &g, blue: &b, alpha: &a)
            #else
            NSAppearance(named: dark ? .darkAqua : .aqua)!.performAsCurrentDrawingAppearance {
                (c.usingColorSpace(.sRGB) ?? c).getRed(&r, green: &g, blue: &b, alpha: &a)
            }
            #endif
            return String(format: "#%02X%02X%02X", Int(round(r * 255)), Int(round(g * 255)), Int(round(b * 255)))
        }
        func h(_ v: Int) -> String { String(format: "#%06X", v) }
        func vars(dark: Bool) -> String {
            let d = dark
            return [
                "--amber-bg: \(hex(Palette.page, dark: d))",
                "--amber-surface: \(h(d ? surface.1 : surface.0))",
                "--amber-fill: \(h(d ? fill.1 : fill.0))",
                "--amber-text: \(hex(Palette.ink, dark: d))",
                "--amber-text-secondary: \(hex(Palette.muted, dark: d))",
                // Solid, never see-through: lines and field edges read the same over any surface.
                "--amber-separator: \(hex(Palette.line, dark: d))",
                "--amber-field: \(d ? "#1A1918" : "#FFFFFF")",
                "--amber-field-border: \(d ? "#7A716A" : "#9A8673")",
                "--amber-accent: \(hex(Palette.amber, dark: d))",
                "--amber-accent-text: \(hex(Palette.amberInk, dark: d))",
                "--amber-accent-soft: \(hex(Palette.amberSoft, dark: d))",
                "--amber-on-accent: \(d ? "#1F1300" : "#FFFFFF")",
                "--amber-danger: \(d ? "#FF6B5E" : "#C62828")",
            ].joined(separator: "; ")
        }
        let css = """
        /* amber-tokens.css (Amber Notes): the variables every app can use, for this device, light and dark. */
        @layer amber-tokens {
          :root { \(vars(dark: false)); --amber-radius: \(radius.0)px; --amber-radius-small: \(radius.1)px;
            --amber-content-max: 1100px; --amber-gutter: clamp(16px, 3.5vw, 40px); --amber-root-font: \(rootFont);
            --amber-font: -apple-system, system-ui, sans-serif; --amber-font-rounded: ui-rounded, -apple-system, system-ui, sans-serif;
            --amber-font-mono: ui-monospace, Menlo, monospace;
            --amber-safe-top: env(safe-area-inset-top, 0px); --amber-safe-right: env(safe-area-inset-right, 0px);
            --amber-safe-bottom: env(safe-area-inset-bottom, 0px); --amber-safe-left: env(safe-area-inset-left, 0px);
            --amber-inset-bottom: 0px; --amber-keyboard: 0px; }
          @media (prefers-color-scheme: dark) { :root { \(vars(dark: true)); } }
        }

        """
        let names = Set(css.matches(of: /--amber-([a-z-]+):/).map { String($0.1) }).sorted()
        return css + "@layer amber-tokens { :root { " + names.map { "--pinto-\($0): var(--amber-\($0));" }.joined(separator: " ") + " } }\n"
    }()
}

#if os(iOS)
/// iOS 26 goes back on a swipe right from anywhere on the screen. A drag that starts in a note's app
/// is the app's (a game's pad, a slider, a drawing), so the swipe back waits for this one, which takes
/// every drag in the app and never keeps a touch from the page. The swipe from the screen's left edge
/// is a gesture of its own and still goes back.
private final class DragsStayInApp: UIPanGestureRecognizer, UIGestureRecognizerDelegate {
    init() {
        super.init(target: nil, action: nil)
        cancelsTouchesInView = false
        delaysTouchesBegan = false
        delaysTouchesEnded = false
        delegate = self
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }

    override func shouldBeRequiredToFail(by other: UIGestureRecognizer) -> Bool {
        var next: UIResponder? = view
        while let r = next {
            if let nav = r as? UINavigationController { return other === nav.interactiveContentPopGestureRecognizer }
            next = r.next
        }
        return false
    }
}
#endif

/// Whether a note's page is in a window, and what it has running: the page starts when its view
/// enters a window and ends when it leaves, even when the view's own state is already gone (the
/// actions are dropped on leaving, so a departed view and its web view aren't kept alive).
@MainActor
final class NotePageLife {
    private(set) var inWindow = false
    var sandbox: NotePageSandbox?
    var opening: Task<Void, Never>?
    private var start: (() -> Void)?
    private var left: (() -> Void)?
    /// In a window before the view handed over its actions: it starts once they come.
    private var waiting = false

    /// The view's actions, handed over each time it's drawn.
    func install(start: @escaping () -> Void, left: @escaping () -> Void) {
        self.start = start
        self.left = left
        if waiting, inWindow { waiting = false; start() }
    }

    func moved(inWindow now: Bool) {
        guard now != inWindow else { return }
        inWindow = now
        if now {
            if let start { start() } else { waiting = true }
        } else {
            waiting = false
            opening?.cancel()
            opening = nil
            sandbox?.disconnect()
            sandbox = nil
            let left = left
            start = nil
            self.left = nil
            left?()
        }
    }
}

#if os(iOS)
private struct PageWindowProbe: UIViewRepresentable {
    let life: NotePageLife
    let visit: Int
    let start: () -> Void
    let left: () -> Void
    func makeUIView(context: Context) -> Probe {
        let v = Probe(life: life)
        v.isUserInteractionEnabled = false
        return v
    }
    func updateUIView(_ v: Probe, context: Context) { life.install(start: start, left: left) }

    final class Probe: UIView {
        let life: NotePageLife
        init(life: NotePageLife) { self.life = life; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError() }
        override func didMoveToWindow() {
            super.didMoveToWindow()
            // After this update, and where it is then: a view moved within one pass never leaves.
            DispatchQueue.main.async { [life, weak self] in life.moved(inWindow: self?.window != nil) }
        }
    }
}

private struct WebViewHost: UIViewRepresentable {
    let view: WKWebView
    func makeUIView(context: Context) -> WKWebView { view }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
#else
private struct PageWindowProbe: NSViewRepresentable {
    let life: NotePageLife
    let visit: Int
    let start: () -> Void
    let left: () -> Void
    func makeNSView(context: Context) -> Probe { Probe(life: life) }
    func updateNSView(_ v: Probe, context: Context) { life.install(start: start, left: left) }

    final class Probe: NSView {
        let life: NotePageLife
        init(life: NotePageLife) { self.life = life; super.init(frame: .zero) }
        required init?(coder: NSCoder) { fatalError() }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            DispatchQueue.main.async { [life, weak self] in life.moved(inWindow: self?.window != nil) }
        }
    }
}

private struct WebViewHost: NSViewRepresentable {
    let view: WKWebView
    func makeNSView(context: Context) -> WKWebView { view }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
#endif

/// Passes the page's messages on without keeping the sandbox alive.
private final class WeakHandler: NSObject, WKScriptMessageHandlerWithReply, WKScriptMessageHandler {
    weak var target: NotePageSandbox?
    init(_ target: NotePageSandbox) { self.target = target }

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void) {
        guard let target else { replyHandler(["ok": false, "error": "The page is closed."], nil); return }
        target.userContentController(c, didReceive: m, replyHandler: replyHandler)
    }

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        target?.userContentController(c, didReceive: m)
    }
}

/// Open-to-interactive time for pages (prototype measurements): from the note opening to the page's
/// first drawn frame. Written only with `-pageTimings`, to Documents/note-page-timings.txt.
@MainActor
enum NotePageTiming {
    static let enabled = ProcessInfo.processInfo.arguments.contains("-pageTimings")
    private static var opened: [UUID: ContinuousClock.Instant] = [:]

    static func open(_ id: UUID) {
        guard enabled else { return }
        opened[id] = .now
    }

    /// Captures only: a line in Documents/note-page-debug.txt.
    static func debug(_ line: String) {
        guard ProcessInfo.processInfo.arguments.contains("-uitest") else { return }
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appending(path: "note-page-debug.txt")
        let l = "\(Date().timeIntervalSince1970) \(line)\n"
        if let h = try? FileHandle(forWritingTo: url) { h.seekToEndOfFile(); h.write(Data(l.utf8)); try? h.close() } else { try? Data(l.utf8).write(to: url) }
    }

    static func shown(_ id: UUID, _ what: String) {
        guard enabled, let start = opened[id] else { return }
        let ms = (ContinuousClock.now - start) / .milliseconds(1)
        let line = "\(what) \(String(format: "%.0f", ms))\n"
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appending(path: "note-page-timings.txt")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write(Data(line.utf8)); try? h.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
        if what == "interactive" { opened[id] = nil }
    }
}

/// What a page asks of the app, for any note showing as an app: in its own screen or as a widget
/// in its parent.
@MainActor
enum NotePageActions {
    /// A note op (tick, set cell, add row…), written to the note's text like typing. Returns the
    /// text before, or nil when nothing changed.
    @discardableResult
    static func apply(_ op: NotePage.Op, to note: Note) throws -> String? {
        let before = note.body
        let after = try NotePage.apply(op, to: before)
        guard after != before else { return nil }
        note.body = after
        note.touch()
        try? note.modelContext?.save()
        return before
    }

    /// A text note that has just become an app: what it held goes into the app's data once
    /// (values.imported: its tables by heading, checklists and text), for the app to start from.
    static func importIfNeeded(_ note: Note) {
        let store = NotePageDataStore.shared
        var doc = store.doc(note.id)
        var values = doc["values"] as? NotePageData.Doc ?? [:]
        guard values["imported"] == nil else { return }
        values["imported"] = NotePageData.imported(from: note.body)
        doc["values"] = values
        store.set(note.id, doc)
    }

    /// A file the note's app may show: one the note or its app's data refers to, on this device.
    static func file(_ id: UUID, note: Note, context: ModelContext) -> URL? {
        let key = id.uuidString.lowercased()
        let data = String(data: NotePageDataStore.shared.docs[note.id] ?? Data(), encoding: .utf8) ?? ""
        guard note.body.lowercased().contains(key) || data.lowercased().contains(key), let a = context.attachment(id), FileStore.exists(a) else { return nil }
        return FileStore.url(for: a.id, filename: a.filename)
    }

    /// The link an app asked to open, if it is one that opens: a web address, an email or a phone
    /// number, and nothing else.
    static func link(_ asked: String?) throws -> URL {
        guard let asked, asked.count <= 2000, let url = URL(string: asked), ["https", "http", "mailto", "tel"].contains(url.scheme?.lowercased() ?? "") else {
            throw NotePage.OpError("Only web, mail and phone links open, up to 2,000 characters.")
        }
        return url
    }

    /// The app's own data and files (amber.store, amber.files). Returns the reply for the page, and
    /// the data before a data change (nil for files), for Undo.
    static func data(_ message: Any, note: Note, context: ModelContext, sync: SyncEngine?,
                     askLink: (String) async -> Bool = { _ in false },
                     open: (AppLinks.Link) throws -> Void = { _ in throw NotePage.OpError("Links to notes open only in the note's own screen.") }) async throws -> (reply: [String: Any], before: NotePageData.Doc?) {
        let m = message as? [String: Any] ?? [:]
        if m["op"] as? String == "note.open" {
            // A link to one of the person's notes or apps (pinto:Work/Acme#Agenda), resolved by title
            // like a [[link]] and opened like one. Only when tapped: an app can't move you on its own.
            guard m["_user"] as? Bool == true else { throw NotePage.OpError("A link to a note opens when the person taps it.") }
            guard let link = AppLinks.parse(m["href"] as? String ?? "") else {
                throw NotePage.OpError("A link to a note is pinto: and the note's title or path, like pinto:Work/Acme or pinto:Acme#Agenda.")
            }
            try open(link)
            return ([:], nil)
        }
        if let op = m["op"] as? String, op.hasPrefix("device.") {
            var d = m
            d["op"] = String(op.dropFirst("device.".count))
            // A link out of the app is a way out for what the app holds (its address can carry
            // anything), so every one is shown in full and asked about first.
            if op == "device.openURL" {
                let url = try link(m["url"] as? String)
                guard await askLink(url.absoluteString) else { throw NotePage.OpError("You didn't open that link.") }
            }
            return (try await NotePageDevice.handle(d, context: context), nil)
        }
        switch m["op"] as? String {
        case "note.summary":
            // The note behind an app is its title and one line the app sets (for the list and search).
            guard let summary = m["text"] as? String, summary.count <= 300 else { throw NotePage.OpError("setSummary takes a line of text, at most 300 characters.") }
            let title = NoteText.title(of: note.body)
            let line = summary.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespaces)
            let body = line.isEmpty ? title : "\(title)\n\n\(line)"
            if body != note.body { note.body = body; note.touch(); try? context.save() }
            return ([:], nil)
        case "file.save":
            guard let b64 = m["base64"] as? String, let bytes = Data(base64Encoded: b64) else { throw NotePage.OpError("Send { name, type, base64 }.") }
            guard bytes.count <= 50 * 1024 * 1024 else { throw NotePage.OpError("Files can be at most 50 MB.") }
            let name = (m["name"] as? String).map { String($0.prefix(200)) } ?? "File"
            let type = (m["type"] as? String).flatMap { UTType(mimeType: $0) } ?? UTType(filenameExtension: (name as NSString).pathExtension) ?? .data
            let a = try FileStore.importData(bytes, filename: name, type: type)
            context.insert(a)
            try? context.save()
            SyncSignal.changed()
            return (["file": ["$file": a.id.uuidString.lowercased(), "name": a.filename, "type": type.preferredMIMEType ?? "application/octet-stream", "size": a.size]], nil)
        case "file.read":
            guard let s = m["id"] as? String, let id = UUID(uuidString: s), let a = context.attachment(id) else { throw NotePage.OpError("No such file.") }
            if !FileStore.exists(a) { _ = await sync?.download(a) }
            guard let bytes = try? Data(contentsOf: FileStore.url(for: a.id, filename: a.filename)) else { throw NotePage.OpError("That file isn't on this device yet.") }
            guard bytes.count <= 20 * 1024 * 1024 else { throw NotePage.OpError("That file is too big to show in the app (20 MB at most).") }
            return (["dataURL": "data:\(a.type.preferredMIMEType ?? "application/octet-stream");base64,\(bytes.base64EncodedString())", "name": a.filename], nil)
        default:
            let store = NotePageDataStore.shared
            let before = store.doc(note.id)
            let (after, made) = try NotePageData.apply(try NotePageData.Op(message), to: before)
            store.set(note.id, after)
            return (["data": after].merging(made.map { ["id": $0] } ?? [:]) { a, _ in a }, before)
        }
    }
}

/// A note that is an app, shown where another note links it on a line of its own: the picture of
/// it from last time,
/// live once you tap it, with Open for the full screen. In other apps and exports it stays a link.
struct NoteAppWidget: View {
    let id: UUID
    let name: String
    let controller: EditorController?
    let remove: () -> Void
    @State private var live = false
    @Environment(\.colorScheme) private var scheme
    @Environment(SyncEngine.self) private var sync: SyncEngine?

    var body: some View {
        let note = controller?.resolveNoteModel(id)
        let page = NotePageStore.shared[id]
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                AppMarkView(size: 13)
                Text(note?.title ?? name)
                    .font(.system(size: EditorMetrics.body * 0.88, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button { controller?.openNote(id) } label: {
                    Label("Open", systemImage: "arrow.up.left.and.arrow.down.right")
                        .font(.system(size: EditorMetrics.body * 0.8, weight: .semibold))
                }
                .buttonStyle(.hoverText)
                .foregroundStyle(Color.amberInk)
                .accessibilityIdentifier("widget.open.\(note?.title ?? name)")
            }
            .padding(.horizontal, 12)
            .frame(height: WidgetMetrics.header)
            Rectangle().fill(Color.line).frame(height: 1)
            ZStack(alignment: .top) {
                if let page, let note, live || NotePageSnapshots.shared.image(id, html: page.html, dark: scheme == .dark, variant: "widget") == nil {
                    NotePageView(noteID: id, html: page.html, text: note.body, snapshotVariant: "widget", scrolls: false,
                                 onUpdate: { op in _ = try NotePageActions.apply(op, to: note) },
                                 onData: { m in try await NotePageActions.data(m, note: note, context: note.modelContext!, sync: sync).reply },
                                 files: { id in note.modelContext.flatMap { NotePageActions.file(id, note: note, context: $0) } })
                        .allowsHitTesting(live)
                } else if let page, let shot = NotePageSnapshots.shared.image(id, html: page.html, dark: scheme == .dark, variant: "widget") {
                    shotView(shot)
                }
                if !live {
                    // The first tap wakes it; the parent keeps scrolling smoothly meanwhile.
                    Color.clear.contentShape(.rect).onTapGesture { live = true }
                        .accessibilityElement()
                        .accessibilityLabel("\(note?.title ?? name), app")
                        .accessibilityHint("Activates it")
                        .accessibilityAddTraits(.isButton)
                        .accessibilityIdentifier("widget.\(note?.title ?? name)")
                }
            }
            .clipped()
        }
        // One solid card: the app's own ground, the header inside it, a solid line round it.
        .background(Color.notePage, in: .rect(cornerRadius: 14, style: .continuous))
        .clipShape(.rect(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.line, lineWidth: 1))
        .contextMenu {
            Button("Open", systemImage: "arrow.right") { controller?.openNote(id) }
            Divider()
            DestructiveMenuButton("Remove Link", systemImage: "link.badge.plus", action: remove)
        }
    }

    @ViewBuilder
    private func shotView(_ image: PImage) -> some View {
        #if os(iOS)
        Image(uiImage: image).resizable().scaledToFill().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).clipped()
        #else
        Image(nsImage: image).resizable().scaledToFill().frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top).clipped()
        #endif
    }
}

/// amber-file:///<id>?w=<width>: one of the note's files, from this device, for <img>/<audio>/<video>.
/// Only files the sandbox's owner allows (the note or its app's data refer to them); a width makes a
/// smaller JPEG for pictures.
private final class FileScheme: NSObject, WKURLSchemeHandler {
    weak var owner: NotePageSandbox?

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        MainActor.assumeIsolated {
            guard let url = task.request.url, let id = UUID(uuidString: url.lastPathComponent), let file = owner?.files(id),
                  var data = try? Data(contentsOf: file) else {
                task.didFailWithError(URLError(.fileDoesNotExist))
                return
            }
            var type = UTType(filenameExtension: file.pathExtension)?.preferredMIMEType ?? "application/octet-stream"
            if let w = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems?.first(where: { $0.name == "w" })?.value.flatMap(Int.init),
               let src = CGImageSourceCreateWithData(data as CFData, nil),
               let img = CGImageSourceCreateThumbnailAtIndex(src, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: min(max(w, 32), 2048) * 2, kCGImageSourceCreateThumbnailWithTransform: true] as CFDictionary) {
                let out = NSMutableData()
                if let dst = CGImageDestinationCreateWithData(out, UTType.jpeg.identifier as CFString, 1, nil) {
                    CGImageDestinationAddImage(dst, img, [kCGImageDestinationLossyCompressionQuality: 0.8] as CFDictionary)
                    if CGImageDestinationFinalize(dst) { data = out as Data; type = "image/jpeg" }
                }
            }
            // CORS-readable, so a canvas or a WebGL texture made from it isn't tainted (with
            // crossOrigin = "anonymous" on the image): the page already may read these bytes.
            task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1",
                                            headerFields: ["Content-Type": type, "Content-Length": "\(data.count)", "Access-Control-Allow-Origin": "*"])!)
            task.didReceive(data)
            task.didFinish()
        }
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}
}
