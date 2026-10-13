import Supabase
import SwiftData
import SwiftUI
import Testing
@testable import Pane
#if os(iOS)
import UIKit
#endif

/// The connect design study (ConnectDesignLab.swift): every alternative, AI, place and state.
/// Offscreen. Runs only when AMBER_HIG_SHOTS is set.
@MainActor @Suite(.serialized) struct ConnectDesignSnapshots {
    typealias Look = ConnectDesign.Look
    static var dir: URL? { ProcessInfo.processInfo.environment["AMBER_HIG_SHOTS"].map { URL(fileURLWithPath: $0) } }

    /// The first look for one AI in one alternative: what the person sees the moment they choose it.
    static func start(_ alt: ConnectDesign.Alt, _ ai: ConnectDesign.AI) -> Look {
        switch alt {
        case .a: Look(alt: .a, ai: ai, pressed: true)
        case .b: Look(alt: .b, ai: ai)
        case .c: Look.foundHere.contains(ai) ? Look(alt: .c, ai: ai, found: [ai]) : Look(alt: .c, ai: ai, picking: true, pressed: true)
        }
    }

    static func state(_ alt: ConnectDesign.Alt, _ ai: ConnectDesign.AI, _ phase: ConnectDesign.Phase) -> Look {
        var look = start(alt, ai)
        look.phase = phase
        look.pressed = false
        return look
    }

    static let phases: [(String, ConnectDesign.Phase?)] = [("1-start", nil), ("2-waiting", .waiting), ("3-connected", .connected), ("4-failed", .failed)]

    /// (name, look): every one is drawn light and dark.
    static func looks(_ alt: ConnectDesign.Alt) -> [(String, Look)] {
        let a = alt.rawValue
        var out: [(String, Look)] = [("\(a)-flow-0-rest", Look(alt: alt))]
        for ai in ConnectDesign.AI.allCases {
            for (name, phase) in phases {
                out.append(("\(a)-flow-\(ai.rawValue)-\(name)", phase.map { state(alt, ai, $0) } ?? start(alt, ai)))
            }
        }
        // Later, from the sidebar: the sheet, empty and with two connected.
        out.append(("\(a)-sheet-0-rest", Look(alt: alt, place: .sheet)))
        out.append(("\(a)-sheet-9-two-connected", Look(alt: alt, place: .sheet, connected: [.chatgpt, .claudeCode])))
        if alt == .c {
            out += [
                ("C-flow-found-all-waiting", Look(alt: .c, phase: .waiting)),
                ("C-flow-found-all-one-done", Look(alt: .c, ai: Look.foundHere[0], phase: .waiting, foundDone: [Look.foundHere[1]])),
                ("C-flow-found-all-connected", Look(alt: .c, phase: .connected, foundDone: Look.foundHere)),
                ("C-flow-use-a-different-ai", Look(alt: .c, picking: true)),
            ]
        }
        return out
    }

    /// The frames of the offscreen films, in order, with how long each holds (seconds).
    static func film(_ alt: ConnectDesign.Alt, _ ai: ConnectDesign.AI) -> [(Look?, Double)] {
        var frames: [(Look?, Double)] = [(Look(alt: alt), 1.6)]
        switch alt {
        case .a:
            frames.append((Look(alt: .a, ai: ai, pressed: true), 1.4))
        case .b:
            frames.append((Look(alt: .b, ai: ai), 1.6))
            frames.append((Look(alt: .b, ai: ai, pressed: true), 0.5))
        case .c:
            if Look.foundHere.contains(ai) {
                frames.append((Look(alt: .c, pressed: true), 0.6))
                frames.append((Look(alt: .c, phase: .waiting), 1.6))
                frames.append((nil, 2.4))
                frames.append((Look(alt: .c, ai: Look.foundHere.first { $0 != ai }, phase: .waiting, foundDone: [ai]), 1.6))
                frames.append((Look(alt: .c, phase: .connected, foundDone: Look.foundHere), 2.2))
                return frames
            }
            frames.append((Look(alt: .c, picking: true), 1.4))
            frames.append((Look(alt: .c, ai: ai, picking: true, pressed: true), 1.2))
        }
        frames.append((state(alt, ai, .waiting), 1.8))
        frames.append((nil, 2.4))
        frames.append((state(alt, ai, .connected), 2.2))
        return frames
    }

    static func screen(_ look: Look) -> some View {
        ConnectDesignScreen(look: look)
            .tint(Color(PColor.paneAccent))
            .environment(\.locale, Locale(identifier: "en_US"))
    }

    static let shared: [(String, AnyView)] = ConnectDesign.AI.allCases.map { ai in
        ("trouble-\(ai.rawValue)", AnyView(ConnectTroubleSheet(ai: ai)))
    }

    /// The film's card for the part that happens in someone else's window.
    static func elsewhere(_ ai: ConnectDesign.AI) -> some View {
        VStack(spacing: 14) {
            ConnectDesign.Mark(ai: ai, size: 64)
            Text(ai == .chatgpt ? "Meanwhile, on ChatGPT\u{2019}s page" : "Meanwhile, in the browser")
                .font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.muted)
            Text(ai == .chatgpt ? "Paste, then Create. Then Allow." : "Allow.")
                .font(.system(size: 28, weight: .heavy)).foregroundStyle(Color.ink)
            Text(ai == .chatgpt ? "ChatGPT\u{2019}s step, not ours. Pinto Notes waits and moves on by itself."
                                : "Our Allow page, opened by \(ai.title). Pinto Notes moves on by itself.")
                .font(.system(size: 14)).foregroundStyle(Color.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(Palette.sheetGround))
    }

    #if os(macOS)
    @Test(arguments: ConnectDesign.Alt.allCases)
    func mac(alt: ConnectDesign.Alt) async throws {
        guard Self.dir != nil else { return }
        for (name, look) in Self.looks(alt) {
            for dark in [true, false] { try await Self.macShot(look, "mac-\(name)-\(dark ? "dark" : "light")", dark: dark) }
        }
        let card = ConnectDesignCard(alt: alt).frame(width: 230).padding(10).background(Color(Palette.sheetGround)).tint(Color(PColor.paneAccent))
        try await AppSnapshotTests.render(card, name: "mac-\(alt.rawValue)-sidebar-card-dark", dark: true, wait: 0.6)
    }

    static func macShot(_ look: Look, _ file: String, dark: Bool) async throws {
        if look.place == .flow {
            try await AppSnapshotTests.shoot(Self.screen(look).containerBackground(for: .window) { Backdrop() }, name: file,
                                             size: WelcomeFlow.size, dark: dark, toolbar: false, card: true, wait: 0.7)
        } else {
            try await AppSnapshotTests.render(Self.screen(look), name: file, dark: dark, wait: 0.6)
        }
    }

    /// Frames for the offscreen films: film-<alt>-<ai>-<nn>-<seconds>.png.
    @Test(arguments: ConnectDesign.Alt.allCases)
    func macFilm(alt: ConnectDesign.Alt) async throws {
        guard Self.dir != nil else { return }
        for ai in [ConnectDesign.AI.chatgpt, .claudeCode] {
            for (i, frame) in Self.film(alt, ai).enumerated() {
                let file = String(format: "film-%@-%@-%02d-%.1f", alt.rawValue, ai.rawValue, i, frame.1)
                if let look = frame.0 {
                    try await Self.macShot(look, file, dark: true)
                } else {
                    try await AppSnapshotTests.shoot(Self.elsewhere(ai).tint(Color(PColor.paneAccent)), name: file, size: WelcomeFlow.size,
                                                     dark: true, toolbar: false, card: true, wait: 0.5)
                }
            }
        }
    }

    @Test func macShared() async throws {
        guard Self.dir != nil else { return }
        for (name, view) in Self.shared {
            try await AppSnapshotTests.render(view.tint(Color(PColor.paneAccent)), name: "mac-shared-\(name)-dark", dark: true, wait: 0.6)
        }
    }
    #endif

    #if os(iOS)
    static func draw(_ view: some View, name: String, dark: Bool, in dir: URL) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(origin: .zero, size: scene.screen.bounds.size)
        window.overrideUserInterfaceStyle = dark ? .dark : .light
        window.rootViewController = UIHostingController(rootView: view)
        window.isHidden = false
        try? await Task.sleep(for: .seconds(0.7))
        let format = UIGraphicsImageRendererFormat()
        format.scale = 3
        let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        window.isHidden = true
        try #require(image.pngData()).write(to: dir.appending(path: "\(name).png"))
    }

    @Test(arguments: ConnectDesign.Alt.allCases)
    func iPhone(alt: ConnectDesign.Alt) async throws {
        guard let dir = Self.dir else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (name, look) in Self.looks(alt) {
            for dark in [true, false] {
                try await Self.draw(Self.screen(look), name: "iphone-\(name)-\(dark ? "dark" : "light")", dark: dark, in: dir)
            }
        }
    }

    @Test func iPhoneShared() async throws {
        guard let dir = Self.dir else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for (name, view) in Self.shared {
            let page = ScrollView { view }.background(Color(Palette.sheetGround)).tint(Color(PColor.paneAccent))
            try await Self.draw(page, name: "iphone-shared-\(name)-dark", dark: true, in: dir)
        }
    }
    #endif
}

/// v3: the one design. The main screen (found something, found nothing) and each AI's journey
/// frame by frame, our side rendered and the other side drawn. Offscreen, AMBER_HIG_SHOTS only.
/// CONNECT_V3_LOOKS picks the looks, e.g. "light-default,dark-default,light-largest" (default: all four).
@MainActor @Suite(.serialized) struct ConnectV3Snapshots {
    typealias AI = ConnectDesign.AI
    static var dir: URL? { ProcessInfo.processInfo.environment["AMBER_HIG_SHOTS"].map { URL(fileURLWithPath: $0).appending(path: "v3") } }
    static let client = SupabaseClient(supabaseURL: URL(string: "http://127.0.0.1:9")!, supabaseKey: "test")

    static var looks: [(dark: Bool, largest: Bool)] {
        let want = ProcessInfo.processInfo.environment["CONNECT_V3_LOOKS"] ?? "light-default,dark-default,light-largest,dark-largest"
        return want.split(separator: ",").map { ($0.hasPrefix("dark"), $0.hasSuffix("largest")) }
    }

    static func ask(_ ai: AI) -> ConnectRequest {
        switch ai {
        case .chatgpt: ConnectRequest(id: UUID(), client_name: "ChatGPT", redirect_host: "chatgpt.com",
                                      redirect_uri: "https://chatgpt.com/connector_platform_oauth_redirect", loopback: false, wants_write: true)
        case .claude: ConnectRequest(id: UUID(), client_name: "Claude", redirect_host: "claude.ai",
                                     redirect_uri: "https://claude.ai/api/mcp/auth_callback", loopback: false, wants_write: true)
        case .other: ConnectRequest(id: UUID(), client_name: "notebot.example", redirect_host: "notebot.example",
                                    redirect_uri: "https://notebot.example/callback", claimed_name: "Notebot", loopback: false, wants_write: true)
        default: ConnectRequest(id: UUID(), client_name: ai.title, redirect_host: "127.0.0.1",
                                redirect_uri: "http://127.0.0.1:33418/callback", claimed_name: ai == .codex ? "codex" : "claude-code",
                                loopback: true, wants_write: true)
        }
    }

    static func allow(_ ai: AI) -> some View {
        ConsentSheet(client: client, requestID: UUID(), initial: .asking(ask(ai)), finish: { _ in })
    }

    #if os(macOS)
    static let foundMac: [AI] = [.claude, .codex]
    /// (name, view). Names: v3-<frame>; the storyboard script labels them.
    static var frames: [(String, AnyView)] {
        let none: [AI] = []
        var out: [(String, AnyView)] = [
            ("main-found", AnyView(ConnectV3Screen(found: foundMac))),
            ("main-none", AnyView(ConnectV3Screen(found: none))),
            ("main-found-all", AnyView(ConnectV3Screen(found: [.chatgpt, .claude, .codex]))),
            ("main-one-connected", AnyView(ConnectV3Screen(found: foundMac, connected: [.claude]))),
            ("main-two-connected", AnyView(ConnectV3Screen(found: foundMac, connected: [.claude, .chatgpt]))),
            ("main-second-waiting", AnyView(ConnectV3Screen(found: foundMac, ai: .chatgpt, phase: .waiting, connected: [.claude]))),
            ("sheet-none", AnyView(ConnectV3Sheet(found: foundMac).frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop()))),
            ("sheet-one-connected", AnyView(ConnectV3Sheet(found: foundMac, connected: [.claude]).frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop()))),
            ("sheet-two-connected", AnyView(ConnectV3Sheet(found: foundMac, connected: [.claude, .chatgpt]).frame(maxWidth: .infinity, maxHeight: .infinity).background(Backdrop()))),
        ]
        // ChatGPT, not on this Mac (used in the browser).
        out += [
            ("chatgpt-1-press", AnyView(ConnectV3Screen(found: none, ai: .chatgpt, pressed: true))),
            ("chatgpt-2-waiting", AnyView(ConnectV3Screen(found: none, ai: .chatgpt, phase: .waiting))),
            ("chatgpt-3-add", AnyView(JourneyBrowser(address: "chatgpt.com/apps", tab: "ChatGPT") { JourneyPages.chatgptAdd })),
            ("chatgpt-4-form", AnyView(JourneyBrowser(address: "chatgpt.com/apps", tab: "ChatGPT") { JourneyPages.chatgptForm })),
            ("chatgpt-5-ourpage", AnyView(JourneyBrowser(address: "pintonotes.com/connect", tab: "Pinto Notes") {
                ZStack(alignment: .top) { JourneyPages.ourPage(for: "ChatGPT"); JourneyPages.openAppAsk.padding(.top, 16) }
            })),
            ("chatgpt-6-allow", AnyView(JourneyOverApp { allow(.chatgpt).frame(width: 420) })),
            ("chatgpt-7-connected", AnyView(ConnectV3Screen(found: none, ai: .chatgpt, phase: .connected))),
            ("chatgpt-8-theirs", AnyView(JourneyBrowser(address: "chatgpt.com", tab: "ChatGPT") { JourneyPages.connected("ChatGPT") })),
        ]
        // Claude, on this Mac.
        out += [
            ("claude-1-press", AnyView(ConnectV3Screen(found: foundMac, ai: .claude, pressed: true))),
            ("claude-2-waiting", AnyView(ConnectV3Screen(found: foundMac, ai: .claude, phase: .waiting))),
            ("claude-3-listing", AnyView(JourneyBrowser(address: "claude.ai/directory/pinto-notes", tab: "Claude") { JourneyPages.claudeListing })),
            ("claude-4-ourpage", AnyView(JourneyBrowser(address: "pintonotes.com/connect", tab: "Pinto Notes") {
                ZStack(alignment: .top) { JourneyPages.ourPage(for: "Claude"); JourneyPages.openAppAsk.padding(.top, 16) }
            })),
            ("claude-5-allow", AnyView(JourneyOverApp { allow(.claude).frame(width: 420) })),
            ("claude-6-connected", AnyView(ConnectV3Screen(found: foundMac, ai: .claude, phase: .connected))),
            ("claude-7-theirs", AnyView(JourneyBrowser(address: "claude.ai/settings/connectors", tab: "Claude") { JourneyPages.connected("Claude") })),
        ]
        // Claude with only the `claude` command on this Mac: added to Claude Code directly, no claude.ai detour.
        let cli: [AI] = [.claude]
        out += [
            ("claudecli-1-press", AnyView(ConnectV3Screen(found: cli, ai: .claude, pressed: true, claudeCLI: true))),
            ("claudecli-2-waiting", AnyView(ConnectV3Screen(found: cli, ai: .claude, phase: .waiting, claudeCLI: true))),
            ("claudecli-3-ourpage", AnyView(JourneyBrowser(address: "pintonotes.com/connect", tab: "Pinto Notes") {
                ZStack(alignment: .top) { JourneyPages.ourPage(for: "Claude Code"); JourneyPages.openAppAsk.padding(.top, 16) }
            })),
            ("claudecli-4-allow", AnyView(JourneyOverApp { allow(.claudeCode).frame(width: 420) })),
            ("claudecli-5-connected", AnyView(ConnectV3Screen(found: cli, ai: .claude, phase: .connected, claudeCLI: true))),
        ]
        // Claude Code and Codex: Pinto Notes adds itself; the AI opens our page for the Allow.
        for ai in [AI.codex] {
            let found: [AI] = foundMac
            out += [
                ("\(ai.rawValue)-1-press", AnyView(ConnectV3Screen(found: found, ai: ai, pressed: true))),
                ("\(ai.rawValue)-2-waiting", AnyView(ConnectV3Screen(found: found, ai: ai, phase: .waiting))),
                ("\(ai.rawValue)-3-ourpage", AnyView(JourneyBrowser(address: "pintonotes.com/connect", tab: "Pinto Notes") {
                    ZStack(alignment: .top) { JourneyPages.ourPage(for: ai.title); JourneyPages.openAppAsk.padding(.top, 16) }
                })),
                ("\(ai.rawValue)-4-allow", AnyView(JourneyOverApp { allow(ai).frame(width: 420) })),
                ("\(ai.rawValue)-5-connected", AnyView(ConnectV3Screen(found: found, ai: ai, phase: .connected))),
                // Not installed after all: it isn't on top, and the fix is to get it.
                ("\(ai.rawValue)-6-failed", AnyView(ConnectV3Screen(found: found.filter { $0 != ai }, ai: ai, phase: .failed))),
            ]
        }
        // Another AI: the link.
        out += [
            ("other-1-press", AnyView(ConnectV3Screen(found: foundMac, ai: .other, pressed: true))),
            ("other-2-waiting", AnyView(ConnectV3Screen(found: foundMac, ai: .other, phase: .waiting))),
            ("other-3-ourpage", AnyView(JourneyBrowser(address: "pintonotes.com/connect", tab: "Pinto Notes") {
                ZStack(alignment: .top) { JourneyPages.ourPage(for: "your AI"); JourneyPages.openAppAsk.padding(.top, 16) }
            })),
            ("other-4-allow", AnyView(JourneyOverApp { allow(.other).frame(width: 420) })),
            ("other-5-connected", AnyView(ConnectV3Screen(found: foundMac, ai: .other, phase: .connected))),
            ("other-6-failed", AnyView(ConnectV3Screen(found: foundMac, ai: .other, phase: .failed))),
            ("chatgpt-9-failed", AnyView(ConnectV3Screen(found: none, ai: .chatgpt, phase: .failed))),
            ("claude-8-failed", AnyView(ConnectV3Screen(found: foundMac, ai: .claude, phase: .failed))),
        ]
        return out
    }

    @Test func mac() async throws {
        guard let dir = Self.dir else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for look in Self.looks {
            let tag = "\(look.dark ? "dark" : "light")-\(look.largest ? "largest" : "default")"
            for (name, view) in Self.frames {
                // The Mac has no text size setting in the app; "largest" is drawn the same.
                if look.largest { continue }
                let screen = view.tint(Color(PColor.paneAccent)).environment(\.locale, Locale(identifier: "en_US"))
                    .containerBackground(for: .window) { Backdrop() }
                let window = NSWindow(contentRect: CGRect(x: -20000, y: -20000, width: WelcomeFlow.size.width, height: WelcomeFlow.size.height),
                                      styleMask: [.borderless], backing: .buffered, defer: false)
                window.isReleasedWhenClosed = false
                window.appearance = NSAppearance(named: look.dark ? .darkAqua : .aqua)
                let host = NSHostingView(rootView: AnyView(screen.ignoresSafeArea()))
                host.appearance = window.appearance
                host.frame = CGRect(origin: .zero, size: WelcomeFlow.size)
                window.contentView = host
                try? await Task.sleep(for: .seconds(name.hasSuffix("allow") ? 1.8 : 0.9))
                host.layoutSubtreeIfNeeded()
                let rep = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
                host.cacheDisplay(in: host.bounds, to: rep)
                window.close()
                try #require(rep.representation(using: .png, properties: [:])).write(to: dir.appending(path: "mac-v3-\(name)-\(tag).png"))
            }
        }
    }
    #endif

    #if os(iOS)
    static let foundPhone: [AI] = [.chatgpt, .claude]
    static var frames: [(String, AnyView)] {
        let none: [AI] = []
        var out: [(String, AnyView)] = [
            ("main-found", AnyView(ConnectV3Screen(found: foundPhone))),
            ("main-none", AnyView(ConnectV3Screen(found: none))),
            ("main-one-connected", AnyView(ConnectV3Screen(found: foundPhone, connected: [.chatgpt]))),
            ("main-two-connected", AnyView(ConnectV3Screen(found: foundPhone, connected: [.chatgpt, .claude]))),
            ("sheet-one-connected", AnyView(ConnectV3Sheet(found: foundPhone, connected: [.chatgpt]))),
            ("sheet-two-connected", AnyView(ConnectV3Sheet(found: foundPhone, connected: [.chatgpt, .claude]))),
            ("chatgpt-1-press", AnyView(ConnectV3Screen(found: foundPhone, ai: .chatgpt, pressed: true))),
            ("chatgpt-2-waiting", AnyView(ConnectV3Screen(found: foundPhone, ai: .chatgpt, phase: .waiting))),
            ("chatgpt-7-connected", AnyView(ConnectV3Screen(found: foundPhone, ai: .chatgpt, phase: .connected))),
            ("chatgpt-9-failed", AnyView(ConnectV3Screen(found: foundPhone, ai: .chatgpt, phase: .failed))),
            ("claude-1-press", AnyView(ConnectV3Screen(found: foundPhone, ai: .claude, pressed: true))),
            ("claude-2-waiting", AnyView(ConnectV3Screen(found: foundPhone, ai: .claude, phase: .waiting))),
            ("claude-3-listing", AnyView(JourneyBrowser(address: "Claude app: Connectors") { JourneyPages.claudeListing.scaleEffect(0.8) })),
            ("claude-4-ourpage", AnyView(JourneyBrowser(address: "pintonotes.com/connect") { JourneyPages.ourPage(for: "Claude", iphone: true) })),
            ("claude-5-allow", AnyView(Color.black.opacity(0.25).ignoresSafeArea().sheet(isPresented: .constant(true)) { allow(.claude) })),
            ("claude-6-connected", AnyView(ConnectV3Screen(found: foundPhone, ai: .claude, phase: .connected))),
            ("claude-7-theirs", AnyView(JourneyBrowser(address: "Claude app: Connectors") { JourneyPages.connected("Claude") })),
            ("claude-8-failed", AnyView(ConnectV3Screen(found: foundPhone, ai: .claude, phase: .failed))),
        ]
        for ai in [AI.codex, .other] {
            out += [
                ("\(ai.rawValue)-1-press", AnyView(ConnectV3Screen(found: foundPhone, ai: ai, pressed: true))),
                ("\(ai.rawValue)-2-waiting", AnyView(ConnectV3Screen(found: foundPhone, ai: ai, phase: .waiting))),
                ("\(ai.rawValue)-5-connected", AnyView(ConnectV3Screen(found: foundPhone, ai: ai, phase: .connected))),
                ("\(ai.rawValue)-6-failed", AnyView(ConnectV3Screen(found: foundPhone, ai: ai, phase: .failed))),
            ]
        }
        return out
    }

    @Test func iPhone() async throws {
        guard let dir = Self.dir else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        for look in Self.looks {
            let tag = "\(look.dark ? "dark" : "light")-\(look.largest ? "largest" : "default")"
            for (name, view) in Self.frames {
                let size = CGSize(width: 393, height: look.largest ? 2400 : 852)
                let window = UIWindow(windowScene: scene)
                window.frame = CGRect(origin: .zero, size: size)
                window.overrideUserInterfaceStyle = look.dark ? .dark : .light
                // Reaches sheets too, which don't inherit the SwiftUI environment.
                window.traitOverrides.preferredContentSizeCategory = look.largest ? .accessibilityExtraExtraExtraLarge : .large
                window.rootViewController = UIHostingController(rootView: view
                    .dynamicTypeSize(look.largest ? .accessibility5 : .large)
                    .tint(Color(PColor.paneAccent)).environment(\.locale, Locale(identifier: "en_US")))
                window.isHidden = false
                try? await Task.sleep(for: .seconds(name.hasSuffix("allow") ? 1.8 : 0.8))
                let format = UIGraphicsImageRendererFormat()
                format.scale = look.largest ? 2 : 3
                let image = UIGraphicsImageRenderer(bounds: window.bounds, format: format).image { _ in
                    window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
                }
                window.rootViewController?.dismiss(animated: false)
                window.isHidden = true
                try #require(image.pngData()).write(to: dir.appending(path: "iphone-v3-\(name)-\(tag).png"))
            }
        }
    }
    #endif
}
