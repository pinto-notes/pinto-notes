import SwiftUI

// Design study, not for shipping: three ways to connect an AI, drawn with the app's own pieces
// (fonts, palette, the amber button, the AI tiles, the welcome picture) so the pictures show what
// the real thing would look like. Every state is an input; nothing here talks to a server.
// Rendered by PaneTests/HIG/ConnectDesignSnapshots.swift and played in the lab window
// (-connectDesignLab A|B|C) for the screen recordings.

enum ConnectDesign {
    enum Alt: String, CaseIterable { case a = "A", b = "B", c = "C" }

    enum AI: String, CaseIterable, Identifiable {
        case chatgpt, claude, claudeCode, codex, other
        var id: String { rawValue }
        var title: String {
            switch self {
            case .chatgpt: "ChatGPT"
            case .claude: "Claude"
            case .claudeCode: "Claude Code"
            case .codex: "Codex"
            case .other: "Another AI"
            }
        }
        /// The name in a sentence.
        var named: String { self == .other ? "Your AI" : title }
        /// Runs in a terminal: the Mac app can add it itself.
        var terminal: Bool { self == .claudeCode || self == .codex }

        /// On iPhone these finish on the Mac: ChatGPT adds apps only on the web, and the terminal
        /// AIs live on the computer.
        var viaMac: Bool {
            #if os(iOS)
            self == .chatgpt || terminal
            #else
            false
            #endif
        }

        /// The one button that starts it.
        var connect: String {
            if viaMac { return "Send to My Mac" }
            return self == .other ? "Copy Link" : "Connect \(title)"
        }

        /// What happens, in one plain line, before the press.
        var promise: String {
            #if os(macOS)
            switch self {
            case .chatgpt: "Needs ChatGPT Plus. We open it and copy the link."
            case .claude: "Claude opens. You choose Connect."
            case .claudeCode, .codex: "It adds itself to \(title). You choose Allow."
            case .other: "We copy a link. Paste it into your AI app."
            }
            #else
            switch self {
            case .chatgpt: "Needs ChatGPT Plus. Your Mac finishes it."
            case .claude: "The Claude app opens. You choose Connect."
            case .claudeCode, .codex: "\(title) lives on your Mac. Your Mac adds it."
            case .other: "We copy a link. Paste it into your AI app."
            }
            #endif
        }

        /// While it is happening: whose step it is now, in a few words.
        var waiting: String {
            if viaMac { return "Your Mac takes it from here." }
            switch self {
            case .chatgpt: return "On ChatGPT\u{2019}s page: paste the link, then Create."
            #if os(macOS)
            case .claude: return "On Claude\u{2019}s page: choose Connect."
            #else
            case .claude: return "In the Claude app: choose Connect."
            #endif
            case .claudeCode, .codex: return "In your browser: choose Allow."
            case .other: return "Link copied. Paste it into your AI app."
            }
        }

        /// The short name of the wait, for spinners.
        var waitingShort: String {
            if viaMac { return "Waiting for your Mac\u{2026}" }
            return self == .other ? "Waiting for your AI\u{2026}" : "Waiting for \(title)\u{2026}"
        }

        /// Why it stopped, said plainly.
        var failed: String {
            if viaMac { return "Your Mac didn\u{2019}t answer. Is Pinto Notes open there?" }
            switch self {
            case .chatgpt: return "ChatGPT didn\u{2019}t finish adding it."
            case .claude: return "Claude\u{2019}s page closed before Connect."
            case .claudeCode, .codex: return "\(title) isn\u{2019}t on this Mac yet."
            case .other: return "No AI has asked to connect yet."
            }
        }

        /// The one way forward from a failure.
        var retry: String {
            if viaMac { return "Send Again" }
            switch self {
            case .claudeCode, .codex: return "Get \(title)"
            case .other: return "Copy Link Again"
            default: return "Try Again"
            }
        }
    }

    enum Phase: String, CaseIterable { case rest, waiting, connected, failed, disconnecting }
    enum Place: String, CaseIterable { case flow, sheet, settings }

    /// One picture's worth of state.
    struct Look {
        var alt: Alt
        var place: Place = .flow
        var ai: AI? = nil
        var phase: Phase = .rest
        /// Already connected before this (sheet and Settings list them).
        var connected: [AI] = []
        /// C: what was found on this device.
        var found: [AI] = Look.foundHere
        /// C: the found ones that are done, while the rest are still going.
        var foundDone: [AI] = []
        /// C: "Use a different AI" is open.
        var picking = false
        /// The lab: the press itself (the button held down).
        var pressed = false

        #if os(macOS)
        static let foundHere: [AI] = [.claude, .claudeCode]
        #else
        static let foundHere: [AI] = [.chatgpt, .claude]
        #endif
    }

    static let title = "Connect your AI"
    static let line = "Your AI can then read and write your notes when you ask it to."
    static let trouble = "Having trouble?"
    static let skip = "Skip for now"
    static let link = "https://mcp.pintonotes.com"
}

// MARK: Shared pieces

extension ConnectDesign {
    /// An AI's mark; Claude Code and Codex carry a small terminal badge so they don't read as twins.
    struct Mark: View {
        let ai: AI
        var size: CGFloat
        var body: some View {
            AITile(ai: ai.title, size: size)
                .overlay(alignment: .bottomTrailing) {
                    if ai.terminal {
                        Image(systemName: "apple.terminal.fill")
                            .font(.system(size: size * 0.24, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: size * 0.4, height: size * 0.4)
                            .background(Color(white: 0.18), in: .rect(cornerRadius: size * 0.1, style: .continuous))
                            .offset(x: size * 0.1, y: size * 0.1)
                    }
                }
        }
    }

    /// The single amber control.
    struct Primary: View {
        let title: String
        var busy = false
        var pressed = false
        var action: () -> Void = {}
        var body: some View {
            Button(title, action: action)
                .buttonStyle(.amberProminent(height: SignInView.Row.height + 6, cornerRadius: SignInView.Row.radius + 2))
                .amberBusy(busy)
                .scaleEffect(pressed ? 0.97 : 1)
                .opacity(pressed ? 0.85 : 1)
        }
    }

    /// A quiet way: grey words, no fill.
    struct Quiet: View {
        let title: String
        var action: () -> Void = {}
        var body: some View {
            Button(action: action) {
                Text(title).frame(minHeight: Metrics.quietHeight).contentShape(.rect)
            }
            .buttonStyle(.hoverLink)
            .font(Metrics.quiet)
            .foregroundStyle(Color.muted)
        }
    }

    /// A state line under a choice: a spinner while waiting, a check once connected.
    struct Status: View {
        let phase: Phase
        let text: String
        var body: some View {
            HStack(spacing: 6) {
                switch phase {
                case .waiting, .disconnecting: ProgressView().controlSize(.small).scaleEffect(0.8).frame(width: 14, height: 14)
                case .connected: Image(systemName: "checkmark.circle.fill").foregroundStyle(.white, .green)
                case .failed: Image(systemName: "exclamationmark.circle.fill").foregroundStyle(.white, Color(red: 0.86, green: 0.33, blue: 0.24))
                case .rest: EmptyView()
                }
                Text(text).foregroundStyle(phase == .rest ? Color.muted : Color.ink)
            }
            .font(Metrics.status)
        }
    }

    enum Metrics {
        #if os(macOS)
        static let title = Font.system(size: 28, weight: .heavy)
        static let line = Font.system(size: 15)
        static let name = Font.system(size: 13, weight: .semibold)
        static let status = Font.system(size: 12)
        static let quiet = Font.system(size: 13, weight: .medium)
        static let quietHeight: CGFloat = 28
        static let sheetTitle = Font.system(size: 22, weight: .heavy)
        #else
        static let title = Font.title.weight(.heavy)
        static let line = Font.body
        static let name = Font.subheadline.weight(.semibold)
        static let status = Font.footnote
        static let quiet = Font.subheadline.weight(.medium)
        static let quietHeight: CGFloat = 44
        static let sheetTitle = Font.title2.weight(.heavy)
        #endif
    }

    /// What is connected, at the top of the sheet and Settings: each with a quiet Disconnect.
    struct ConnectedList: View {
        let rows: [AI]
        /// The one being disconnected right now.
        var going: AI? = nil
        var body: some View {
            VStack(spacing: 0) {
                ForEach(Array(rows.enumerated()), id: \.element) { i, ai in
                    if i > 0 { Divider().padding(.leading, 44) }
                    HStack(spacing: 10) {
                        Mark(ai: ai, size: 28)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(ai.title).font(Metrics.name).foregroundStyle(Color.ink)
                            Text(going == ai ? "Disconnecting\u{2026}" : "Connected").font(Metrics.status).foregroundStyle(Color.muted)
                        }
                        Spacer(minLength: 8)
                        if going == ai {
                            ProgressView().controlSize(.small)
                        } else {
                            Button("Disconnect") {}
                                .buttonStyle(.hoverText)
                                .font(Metrics.status)
                                .foregroundStyle(Color.muted)
                        }
                    }
                    .padding(.vertical, 9)
                    .padding(.horizontal, 12)
                    .opacity(going == ai ? 0.7 : 1)
                }
            }
            .background(Color(Palette.field), in: .rect(cornerRadius: 12, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.line, lineWidth: 1))
        }
    }
}

// MARK: A: the tile is the button

/// Five big AI tiles. Pressing one starts it; the tile itself shows what is happening, and one
/// line under the grid says whose step it is. No filled button on the main path at all.
struct ConnectDesignA: View {
    let look: ConnectDesign.Look
    typealias AI = ConnectDesign.AI

    private func phase(_ ai: AI) -> ConnectDesign.Phase {
        if look.ai == ai { return look.phase }
        return look.connected.contains(ai) ? .connected : .rest
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Self.gap), count: 3)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LazyVGrid(columns: columns, spacing: Self.gap) {
                ForEach(AI.allCases) { ai in tile(ai) }
            }
            if let ai = look.ai {
                line(ai)
                    .font(ConnectDesign.Metrics.line)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder private func line(_ ai: AI) -> some View {
        switch look.phase {
        case .rest: Text(ai.promise).foregroundStyle(Color.muted)
        case .waiting: Text(ai.waiting).foregroundStyle(Color.ink)
        case .failed: Text(ai.failed).foregroundStyle(Color.ink)
        case .connected: Text("\(ai.named) is connected. Moving on\u{2026}").foregroundStyle(Color.ink)
        case .disconnecting: Text("\(ai.title) loses access right away.").foregroundStyle(Color.muted)
        }
    }

    private func tile(_ ai: AI) -> some View {
        let p = phase(ai)
        let lit = look.ai == ai && (p == .waiting || p == .failed || look.pressed)
        let busy = look.ai != nil && look.ai != ai && (look.phase == .waiting || look.phase == .connected)
        let shape = RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
        return Button {} label: {
            VStack(spacing: 8) {
                ConnectDesign.Mark(ai: ai, size: Self.mark)
                    .overlay(alignment: .topTrailing) {
                        if p == .connected {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: Self.mark * 0.38, weight: .semibold))
                                .foregroundStyle(.white, .green)
                                .offset(x: Self.mark * 0.18, y: -Self.mark * 0.18)
                        }
                    }
                Text(ai.title).font(ConnectDesign.Metrics.name).foregroundStyle(Color.ink).lineLimit(1).minimumScaleFactor(0.8)
                status(ai, p)
            }
            .frame(maxWidth: .infinity, minHeight: Self.height)
            .padding(.vertical, 10)
            .background(lit ? Color.amberSoft : Color(Palette.field), in: shape)
            .overlay(shape.strokeBorder(lit ? Color(Palette.amber) : Color(Palette.fieldHairline), lineWidth: lit ? 1.5 : 1))
            .scaleEffect(look.pressed && look.ai == ai ? 0.96 : 1)
            .opacity(busy ? 0.45 : 1)
            .contentShape(shape)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private func status(_ ai: AI, _ p: ConnectDesign.Phase) -> some View {
        switch p {
        case .rest: Text(" ").font(ConnectDesign.Metrics.status)
        case .waiting: ConnectDesign.Status(phase: .waiting, text: "Waiting\u{2026}")
        case .connected:
            if look.place == .flow {
                Text("Connected").font(ConnectDesign.Metrics.status).foregroundStyle(Color.muted)
            } else {
                Text("Disconnect").font(ConnectDesign.Metrics.status).foregroundStyle(Color.muted).underline()
            }
        case .failed:
            Text(ai.retry).font(ConnectDesign.Metrics.status.weight(.semibold)).foregroundStyle(Color.amberInk)
                .lineLimit(1).minimumScaleFactor(0.8)
        case .disconnecting: ConnectDesign.Status(phase: .disconnecting, text: "Disconnecting\u{2026}")
        }
    }

    #if os(macOS)
    static let gap: CGFloat = 10, radius: CGFloat = 12, mark: CGFloat = 40, height: CGFloat = 92
    #else
    static let gap: CGFloat = 10, radius: CGFloat = 16, mark: CGFloat = 46, height: CGFloat = 104
    #endif
}

// MARK: B: which AI do you use?

/// A row of small icons; picking one shows one big amber button that does it. The button turns
/// quiet while the other side works, and becomes the fix if it fails.
struct ConnectDesignB: View {
    let look: ConnectDesign.Look
    typealias AI = ConnectDesign.AI

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .top, spacing: 0) {
                ForEach(AI.allCases) { ai in icon(ai).frame(maxWidth: .infinity) }
            }
            if let ai = look.ai {
                VStack(alignment: .leading, spacing: 12) {
                    switch look.phase {
                    case .rest:
                        Text(ai.promise).font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                        ConnectDesign.Primary(title: ai.connect, pressed: look.pressed)
                    case .waiting:
                        Text(ai.waiting).font(ConnectDesign.Metrics.line).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                        waitingBar(ai)
                    case .connected:
                        done(ai)
                    case .failed:
                        ConnectDesign.Status(phase: .failed, text: ai.failed).fixedSize(horizontal: false, vertical: true)
                        ConnectDesign.Primary(title: ai.retry)
                    case .disconnecting:
                        ConnectDesign.Status(phase: .disconnecting, text: "Disconnecting \(ai.title)\u{2026}")
                    }
                }
                .transition(.opacity.combined(with: .offset(y: 6)))
            } else {
                Text("Pick yours. You can add more later.")
                    .font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted)
            }
        }
    }

    /// The button turned quiet while it works: no second thing to press.
    private func waitingBar(_ ai: AI) -> some View {
        HStack(spacing: 10) {
            ProgressView().controlSize(.small)
            Text(ai.waitingShort).font(ConnectDesign.Metrics.name).foregroundStyle(Color.ink)
        }
        .frame(maxWidth: .infinity, minHeight: SignInView.Row.height + 6)
        .background(Color(Palette.field), in: .rect(cornerRadius: SignInView.Row.radius + 2, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: SignInView.Row.radius + 2, style: .continuous).strokeBorder(Color(Palette.fieldHairline), lineWidth: 1))
    }

    private func done(_ ai: AI) -> some View {
        HStack(spacing: 12) {
            ConnectDesign.Mark(ai: ai, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text("\(ai.named) is connected").font(ConnectDesign.Metrics.name).foregroundStyle(Color.ink)
                Text(look.place == .flow ? "Moving on\u{2026}" : "Ask \(ai.title) about your notes any time.")
                    .font(ConnectDesign.Metrics.status).foregroundStyle(Color.muted)
            }
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(.white, .green)
        }
        .padding(12)
        .background(Color(Palette.field), in: .rect(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color(Palette.fieldHairline), lineWidth: 1))
    }

    private func icon(_ ai: AI) -> some View {
        let picked = look.ai == ai
        let dim = look.ai != nil && !picked
        let ring = RoundedRectangle(cornerRadius: (Self.mark + 8) * 0.3, style: .continuous)
        return VStack(spacing: 6) {
            ConnectDesign.Mark(ai: ai, size: Self.mark)
                .padding(4)
                .overlay(ring.strokeBorder(picked ? Color(Palette.amber) : .clear, lineWidth: 2))
                .overlay(alignment: .topTrailing) {
                    if look.connected.contains(ai) || (picked && look.phase == .connected) {
                        Image(systemName: "checkmark.circle.fill").font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white, .green).offset(x: 3, y: -3)
                    }
                }
            Text(ai.title)
                .font(.system(size: Self.label, weight: picked ? .semibold : .regular))
                .foregroundStyle(picked ? Color.ink : Color.muted)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .opacity(dim ? 0.5 : 1)
    }

    #if os(macOS)
    static let mark: CGFloat = 40, label: CGFloat = 11
    #else
    static let mark: CGFloat = 44, label: CGFloat = 12
    #endif
}

// MARK: C: what's already here

/// Looks for AI apps on this device and offers the ones it found as one sentence and one button.
/// Every other AI is one quiet link away, as a plain list where each row starts its AI.
struct ConnectDesignC: View {
    let look: ConnectDesign.Look
    typealias AI = ConnectDesign.AI

    private var found: [AI] { look.found }

    private var names: String {
        switch found.count {
        case 0: ""
        case 1: found[0].title
        case 2: "\(found[0].title) and \(found[1].title)"
        default: found.dropLast().map(\.title).joined(separator: ", ") + " and " + found.last!.title
        }
    }

    #if os(macOS)
    private static let here = "this Mac"
    #else
    private static let here = "this iPhone"
    #endif

    private var button: String {
        found.count == 1 ? found[0].connect : found.count == 2 ? "Connect Both" : "Connect All \(found.count)"
    }

    private var promise: String {
        if found.count == 1 { return found[0].promise }
        #if os(macOS)
        return "One click. Then each asks you to allow it."
        #else
        return "One tap. Then each asks you to allow it."
        #endif
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if look.picking || found.isEmpty {
                list
                if !found.isEmpty { ConnectDesign.Quiet(title: "Back to \(names)") }
            } else {
                hero
                if look.phase == .rest { ConnectDesign.Quiet(title: "Use a different AI") }
            }
        }
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: -8) {
                ForEach(found) { ai in ConnectDesign.Mark(ai: ai, size: 48).zIndex(ai == found.first ? 1 : 0) }
            }
            Text("\(names) \(found.count == 1 ? "is" : "are") on \(Self.here).")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(Color.ink)
                .fixedSize(horizontal: false, vertical: true)
            if look.phase == .rest {
                Text(promise).font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                ConnectDesign.Primary(title: button, pressed: look.pressed)
            } else {
                rows(found)
                if look.phase == .connected { moving }
                if look.phase == .failed, let ai = failing { ConnectDesign.Primary(title: ai.retry) }
            }
        }
    }

    private var failing: AI? { found.first { phase($0) == .failed } ?? look.ai }

    private var moving: some View {
        Text("Moving on\u{2026}").font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted)
    }

    /// Every AI as a row: pressing a row starts it, and the row shows how it is going.
    private var list: some View {
        VStack(alignment: .leading, spacing: 12) {
            rows(AI.allCases)
            if let ai = look.ai {
                switch look.phase {
                case .rest: Text(ai.promise).font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted).fixedSize(horizontal: false, vertical: true)
                case .connected: moving
                case .failed: ConnectDesign.Primary(title: ai.retry)
                default: EmptyView()
                }
            }
        }
    }

    private func rows(_ ais: [AI]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(ais.enumerated()), id: \.element) { i, ai in
                if i > 0 { Divider().padding(.leading, 52) }
                row(ai)
            }
        }
        .background(Color(Palette.field))
        .clipShape(.rect(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color(Palette.fieldHairline), lineWidth: 1))
    }

    private func row(_ ai: AI) -> some View {
        let p = phase(ai)
        let lit = look.picking && look.ai == ai && (look.pressed || p == .waiting)
        let dim = look.picking && look.ai != nil && look.ai != ai
        return HStack(spacing: 12) {
            ConnectDesign.Mark(ai: ai, size: Self.mark)
            VStack(alignment: .leading, spacing: 2) {
                Text(ai.title).font(ConnectDesign.Metrics.name).foregroundStyle(Color.ink)
                if p != .rest {
                    ConnectDesign.Status(phase: p, text: text(ai)).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            if p == .rest {
                Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
            }
        }
        .padding(.vertical, Self.rowPad)
        .padding(.horizontal, 12)
        .background(lit ? Color.amberSoft : .clear)
        .opacity(dim ? 0.45 : 1)
    }

    private func phase(_ ai: AI) -> ConnectDesign.Phase {
        if look.foundDone.contains(ai) { return .connected }
        if look.connected.contains(ai) { return .connected }
        if look.picking { return look.ai == ai ? look.phase : .rest }
        if look.ai == nil || look.ai == ai { return look.phase }
        return .waiting
    }

    private func text(_ ai: AI) -> String {
        switch phase(ai) {
        case .waiting: ai.waiting
        case .connected: "Connected"
        case .failed: ai.failed
        case .disconnecting: "Disconnecting\u{2026}"
        case .rest: ""
        }
    }

    #if os(macOS)
    static let mark: CGFloat = 30, rowPad: CGFloat = 8
    #else
    static let mark: CGFloat = 34, rowPad: CGFloat = 10
    #endif
}

// MARK: Where they sit

/// One alternative in one place: the first-run step, the Connect an AI sheet, or Settings.
struct ConnectDesignScreen: View {
    let look: ConnectDesign.Look
    @Environment(\.colorScheme) private var scheme

    @ViewBuilder var content: some View {
        switch look.alt {
        case .a: ConnectDesignA(look: look)
        case .b: ConnectDesignB(look: look)
        case .c: ConnectDesignC(look: look)
        }
    }

    /// The sheet and Settings list what is connected; A shows it on the tiles instead.
    private var listed: [ConnectDesign.AI] {
        guard look.alt != .a else { return [] }
        var rows = look.connected
        if look.phase == .disconnecting, let ai = look.ai, !rows.contains(ai) { rows.insert(ai, at: 0) }
        return rows
    }

    /// Only quiet ways at the foot: the step moves on by itself once the connection is seen.
    @ViewBuilder private var foot: some View {
        VStack(spacing: 8) {
            HStack(spacing: 28) {
                if look.place == .flow, look.phase != .connected { ConnectDesign.Quiet(title: ConnectDesign.skip) }
                ConnectDesign.Quiet(title: ConnectDesign.trouble)
            }
        }
        .frame(maxWidth: .infinity)
    }

    var body: some View {
        switch look.place {
        case .flow: flow
        case .sheet: sheet
        case .settings: settings
        }
    }

    private var sheetTitle: String { look.alt == .b && listed.isEmpty ? "Which AI do you use?" : "Connect an AI" }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(look.alt == .b ? "Which AI do you use?" : ConnectDesign.title)
                .font(ConnectDesign.Metrics.title).tracking(-0.4).foregroundStyle(Color.ink)
            Text(ConnectDesign.line)
                .font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted).lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(0..<3) { _ in Capsule().fill(.tint).frame(height: 4) }
        }
        .frame(width: 96)
    }

    @ViewBuilder private var flow: some View {
        #if os(macOS)
        CardLayout {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Label("Back", systemImage: "chevron.left").font(.subheadline.weight(.semibold)).foregroundStyle(Color.muted)
                    Spacer()
                    progress
                }
                .frame(height: 24)
                VStack(alignment: .leading, spacing: 20) {
                    heading
                    content
                }
                .padding(.top, 28)
                Spacer(minLength: 12)
                foot
            }
            .padding(.horizontal, 52)
            .padding(.top, 26)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        #else
        ScrollView {
            VStack(spacing: 0) {
                Color.clear.frame(height: 150).overlay { WelcomeFlow.picture }.clipped()
                VStack(alignment: .leading, spacing: 20) {
                    progress
                    heading
                    content
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
            }
        }
        .safeAreaInset(edge: .bottom) { foot.padding(.horizontal, 24).background { Backdrop() } }
        .ignoresSafeArea(.container, edges: .top)
        .background { Backdrop() }
        #endif
    }

    @ViewBuilder private var sheet: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text(sheetTitle).font(ConnectDesign.Metrics.sheetTitle).tracking(-0.3).foregroundStyle(Color.ink)
                Spacer()
                Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.muted)
                    .frame(width: 26, height: 26).background(.fill.tertiary, in: .circle)
            }
            Text(ConnectDesign.line).font(.system(size: 13)).foregroundStyle(Color.muted).padding(.top, 6).padding(.bottom, 18)
            VStack(alignment: .leading, spacing: 16) {
                if !listed.isEmpty {
                    ConnectDesign.ConnectedList(rows: listed, going: look.phase == .disconnecting ? look.ai : nil)
                    Text("Connect another").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
                }
                content
            }
            ConnectDesign.Quiet(title: ConnectDesign.trouble).padding(.top, 14).frame(maxWidth: .infinity)
        }
        .padding(28)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(Palette.sheetGround))
        #else
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text(ConnectDesign.line).foregroundStyle(Color.muted)
                    if !listed.isEmpty { ConnectDesign.ConnectedList(rows: listed, going: look.phase == .disconnecting ? look.ai : nil) }
                    content
                    ConnectDesign.Quiet(title: ConnectDesign.trouble).frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .background(Color(Palette.sheetGround))
            .navigationTitle(sheetTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") {}.foregroundStyle(Color.muted) } }
        }
        #endif
    }

    @ViewBuilder private var settings: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 0) {
            ZStack {
                Text("Connect an AI").font(.system(size: 15, weight: .bold)).foregroundStyle(Color.ink)
                HStack {
                    Image(systemName: "chevron.left").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.muted)
                        .frame(width: 28, height: 28).background(.fill.tertiary, in: .circle)
                    Spacer()
                    Text("Done").font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.muted)
                }
            }
            .padding(.bottom, 18)
            VStack(alignment: .leading, spacing: 16) {
                if !listed.isEmpty {
                    Text("Connected").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
                    ConnectDesign.ConnectedList(rows: listed, going: look.phase == .disconnecting ? look.ai : nil)
                }
                Text(listed.isEmpty ? ConnectDesign.line : "Connect another").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
                content
            }
            Spacer(minLength: 16)
            ConnectDesign.Quiet(title: ConnectDesign.trouble).frame(maxWidth: .infinity)
        }
        .padding(20)
        .frame(width: 460, height: 660, alignment: .topLeading)
        .background(Color(Palette.sheetGround))
        #else
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if !listed.isEmpty {
                        Text("CONNECTED").font(.footnote).foregroundStyle(Color.muted)
                        ConnectDesign.ConnectedList(rows: listed, going: look.phase == .disconnecting ? look.ai : nil)
                    }
                    Text(listed.isEmpty ? ConnectDesign.line : "Connect another").font(.footnote).foregroundStyle(Color.muted)
                    content
                    ConnectDesign.Quiet(title: ConnectDesign.trouble).frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .background(Color(Palette.sheetGround))
            .navigationTitle("Connect an AI")
            .navigationBarTitleDisplayMode(.large)
        }
        #endif
    }
}

// MARK: Having trouble?

/// Everything technical, for one AI, behind the one quiet link.
struct ConnectTroubleSheet: View {
    let ai: ConnectDesign.AI

    private var items: [(String, String?)] {
        switch ai {
        case .chatgpt: [("Add it by hand in ChatGPT: Plugins, +, Add custom MCP server. Name: Pinto Notes. Authentication: OAuth.", nil),
                        ("The link", ConnectDesign.link),
                        ("Only + Create plugin in the menu? Turn on Developer mode in ChatGPT Settings, Security and login.", nil)]
        case .claude: [("Older Claude app, or Pinto Notes isn\u{2019}t in its list? Add it as a custom connector instead:", nil),
                       ("Add as custom connector", "claude.ai/customize/connectors"),
                       ("The link", ConnectDesign.link)]
        case .claudeCode: [("Run this in your terminal yourself:", nil),
                           ("Command", "claude mcp add --scope user --transport http pinto-notes \(ConnectDesign.link) && claude mcp login pinto-notes")]
        case .codex: [("Run this in your terminal yourself:", nil),
                      ("Command", "codex mcp add pinto-notes --url \(ConnectDesign.link)")]
        case .other: [("Any app that can add an MCP server can use your notes. Give it this address; when it asks, choose Allow in Pinto Notes.", nil),
                      ("The link", ConnectDesign.link),
                      ("App wants a token instead? Make one under Options in the next step.", nil)]
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Having trouble with \(ai.title)?").font(.system(size: 17, weight: .bold)).foregroundStyle(Color.ink)
                Spacer()
                Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.muted)
                    .frame(width: 26, height: 26).background(.fill.tertiary, in: .circle)
            }
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                if let value = item.1 {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(item.0).font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
                        HStack(alignment: .top) {
                            Text(value).font(.system(size: 12, design: .monospaced)).foregroundStyle(Color.ink).textSelection(.enabled)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer(minLength: 8)
                            Text("Copy").font(.system(size: 12, weight: .semibold)).foregroundStyle(Color.muted)
                        }
                        .padding(10)
                        .background(Color(Palette.field), in: .rect(cornerRadius: 8))
                    }
                } else {
                    Text(item.0).font(.system(size: 13)).foregroundStyle(Color.ink).fixedSize(horizontal: false, vertical: true)
                }
            }
            Toggle("Read only", isOn: .constant(false)).font(.system(size: 13)).foregroundStyle(Color.ink)
            Text("Read only lets the AI look things up but not change notes.").font(.system(size: 11)).foregroundStyle(Color.muted)
        }
        .padding(24)
        #if os(macOS)
        .frame(width: 440)
        #endif
        .background(Color(Palette.sheetGround))
    }
}

// MARK: The sidebar card, per alternative

/// What the sidebar card says. A and B keep today's card (it opens their sheet); C names what it
/// found, so the card itself is the one-click offer.
struct ConnectDesignCard: View {
    let alt: ConnectDesign.Alt
    var body: some View {
        if alt == .c {
            SidebarCardShell(id: "design.card", title: "Connect Claude", line: "It\u{2019}s on this Mac. One click.",
                             button: "Connect", opensWeb: false, action: {}, onClose: {}) { size in
                ForEach(Array(["Claude", "Claude Code"].enumerated()), id: \.offset) { i, ai in
                    AITile(ai: ai, size: size * 0.86).rotationEffect(.degrees(Double(i) * 9 - 4)).offset(x: CGFloat(i) * size * 0.42 - size * 0.2)
                }
            }
        } else {
            ConnectCard(onConnect: {}, onClose: {})
        }
    }
}

// MARK: The lab window (recordings)

/// Plays one press in one alternative on a loop, in a real window: rest, the press, waiting,
/// connected. Opened with -connectDesignLab A|B|C.
struct ConnectDesignLab: View {
    let alt: ConnectDesign.Alt
    @State private var look: ConnectDesign.Look

    init(alt: ConnectDesign.Alt) {
        self.alt = alt
        _look = State(initialValue: Self.start(alt))
    }

    static func start(_ alt: ConnectDesign.Alt) -> ConnectDesign.Look {
        switch alt {
        case .a: .init(alt: .a)
        case .b: .init(alt: .b)
        case .c: .init(alt: .c)
        }
    }

    var body: some View {
        ConnectDesignScreen(look: look)
            .tint(Color(PColor.paneAccent))
            .task { await play() }
    }

    private func set(_ change: (inout ConnectDesign.Look) -> Void) {
        withAnimation(.smooth(duration: 0.3)) { change(&look) }
    }

    private func play() async {
        while !Task.isCancelled {
            look = Self.start(alt)
            try? await Task.sleep(for: .seconds(1.2))
            switch alt {
            case .a:
                set { $0.ai = .claude; $0.pressed = true }
                try? await Task.sleep(for: .seconds(0.18))
                set { $0.pressed = false; $0.phase = .waiting }
                try? await Task.sleep(for: .seconds(2.2))
                set { $0.phase = .connected }
            case .b:
                set { $0.ai = .claude }
                try? await Task.sleep(for: .seconds(1.0))
                set { $0.pressed = true }
                try? await Task.sleep(for: .seconds(0.18))
                set { $0.pressed = false; $0.phase = .waiting }
                try? await Task.sleep(for: .seconds(2.2))
                set { $0.phase = .connected }
            case .c:
                set { $0.pressed = true }
                try? await Task.sleep(for: .seconds(0.18))
                set { $0.pressed = false; $0.phase = .waiting }
                try? await Task.sleep(for: .seconds(1.4))
                set { $0.foundDone = [.claudeCode] }
                try? await Task.sleep(for: .seconds(1.4))
                set { $0.foundDone = [.claudeCode, .claude]; $0.phase = .connected }
            }
            try? await Task.sleep(for: .seconds(2.0))
        }
    }
}
