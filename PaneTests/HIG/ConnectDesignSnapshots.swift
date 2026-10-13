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
