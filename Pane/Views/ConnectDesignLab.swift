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

// MARK: - v3: what's on this device first, every AI said plainly

/// One design (the owner's pick after A/B/C): the AIs found on this device as large choices, the
/// rest as a quiet list under them, the way Bring your notes lists "From another app". Each AI
/// carries one plain line saying what it is, so someone who doesn't code sees at once which is theirs.
enum ConnectV3 {
    typealias AI = ConnectDesign.AI

    /// What each AI is for, in a few plain words. Claude Code has no choice of its own: a Claude
    /// connector reaches it too (code.claude.com/docs/en/mcp). Codex does: a custom app added in
    /// ChatGPT doesn't reach Codex, which keeps its own list (learn.chatgpt.com/docs/extend/mcp).
    static func line(_ ai: AI) -> String {
        switch ai {
        case .chatgpt: "Chat with ChatGPT"
        case .claude: "Chat with Claude, and Claude Code"
        case .claudeCode: "Claude for coding"
        case .codex: "ChatGPT for coding"
        case .other: "Any other app that can add a connector"
        }
    }

    /// The choices offered, in order.
    static let all: [AI] = [.chatgpt, .claude, .codex, .other]

    /// When nothing is found: the two most people use.
    static let popular: [AI] = [.chatgpt, .claude]

    #if os(macOS)
    static let here = "On this Mac"
    #else
    static let here = "On this iPhone"
    #endif
    static let others = "Other AIs"

    /// While it happens: where the person finishes, in a few words. `claudeCLI`: only the `claude`
    /// command is on this Mac (no Claude app), so Claude means adding it to Claude Code directly.
    static func waiting(_ ai: AI, claudeCLI: Bool = false) -> String {
        #if os(macOS)
        if ai == .claude, claudeCLI { return "Adding it to Claude Code\u{2026}" }
        return switch ai {
        case .chatgpt: "Finish on chatgpt.com. The link is copied."
        case .claude: "Finish in Claude: choose Connect."
        case .claudeCode, .codex: "Adding it to \(ai.title)\u{2026}"
        case .other: "Link copied. Paste it in your AI app."
        }
        #else
        return switch ai {
        case .claude: "Finish in the Claude app: choose Connect."
        case .other: "Link copied. Paste it in your AI app."
        default: "Sent to your Mac. Finish there."
        }
        #endif
    }

    static func failed(_ ai: AI) -> String { ai.failed }

    /// Finding the AIs without asking anything of the person: no dialog, no permission.
    /// Mac: Launch Services knows installed apps by bundle id (NSWorkspace), and the command-line
    /// AIs are files in the usual install places. iPhone: canOpenURL for schemes declared in
    /// LSApplicationQueriesSchemes, which shows nothing either.
    enum Detect {
        #if os(macOS)
        static let apps: [(AI, [String])] = [
            (.chatgpt, ["com.openai.chat"]),
            (.claude, ["com.anthropic.claudefordesktop"]),
            (.codex, ["com.openai.codex"]),
        ]
        static let commands: [(AI, String)] = [(.claude, "claude"), (.codex, "codex")]

        /// Where installers put these commands; an app started from the Dock has a short PATH, so
        /// the usual places are looked at too.
        static func places() -> [String] {
            let home = FileManager.default.homeDirectoryForCurrentUser.path
            let path = (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init)
            return path + ["/opt/homebrew/bin", "/usr/local/bin", "\(home)/.local/bin", "\(home)/.claude/local",
                           "\(home)/.npm-global/bin", "\(home)/.bun/bin", "\(home)/.volta/bin"]
        }

        static func installed() -> [AI] {
            var out: Set<AI> = []
            for (ai, ids) in apps where ids.contains(where: { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }) {
                out.insert(ai)
            }
            let dirs = places()
            for (ai, name) in commands where dirs.contains(where: { FileManager.default.isExecutableFile(atPath: "\($0)/\(name)") }) {
                out.insert(ai)
            }
            return ConnectV3.all.filter(out.contains)
        }

        /// Claude Code without the Claude app: Claude is then added to Claude Code directly (a hidden
        /// `claude mcp add`), which works on a claude.ai login and on an API key alike. With the app
        /// there too, the claude.ai connector covers both.
        static func claudeCLIOnly() -> Bool {
            NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.anthropic.claudefordesktop") == nil
                && places().contains { FileManager.default.isExecutableFile(atPath: "\($0)/claude") }
        }
        #else
        static let schemes: [(AI, String)] = [(.chatgpt, "chatgpt://"), (.claude, "claude://")]

        static func installed() -> [AI] {
            schemes.filter { UIApplication.shared.canOpenURL(URL(string: $0.1)!) }.map(\.0)
        }
        #endif
    }
}

/// The v3 choices: found first and large, the rest small and quiet. Every state is an input.
struct ConnectV3Choices: View {
    typealias AI = ConnectDesign.AI
    /// Found on this device.
    var found: [AI]
    var ai: AI? = nil
    var phase: ConnectDesign.Phase = .rest
    var pressed = false
    /// Connected already (in this step or before): each row says so, and stays where it is.
    var connected: [AI] = []
    /// Claude is here only as the `claude` command: pressing Claude adds it to Claude Code directly.
    var claudeCLI = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var top: [AI] { found.isEmpty ? ConnectV3.popular : found }
    private var rest: [AI] { ConnectV3.all.filter { !top.contains($0) } }
    /// Something is connected: the screen's own button (Continue, Done) is the orange one, so a
    /// fix after a failure is quiet.
    private var anyConnected: Bool { !connected.isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if !found.isEmpty { header(ConnectV3.here) }
            VStack(spacing: Big.gap) { ForEach(top) { big($0) } }
            // The fix sits under the group that holds the AI that failed.
            if let ai, phase == .failed, top.contains(ai) { fix(ai) }
            header(ConnectV3.others).padding(.top, 14)
            let shape = RoundedRectangle(cornerRadius: Big.radius, style: .continuous)
            VStack(spacing: 0) {
                ForEach(Array(rest.enumerated()), id: \.element) { i, ai in
                    if i > 0 { Divider().padding(.leading, Small.mark + 22) }
                    small(ai)
                }
            }
            .background(Color(Palette.field))
            .clipShape(shape)
            .overlay(shape.strokeBorder(Color(Palette.fieldHairline), lineWidth: 1))
            if let ai, phase == .failed, rest.contains(ai) { fix(ai) }
        }
    }

    @ViewBuilder private func fix(_ ai: AI) -> some View {
        if anyConnected {
            Button(ai.retry) {}.buttonStyle(.plain).font(Small.title).foregroundStyle(Color.amberInk).padding(.top, 2)
        } else {
            ConnectDesign.Primary(title: ai.retry).padding(.top, 4)
        }
    }

    private func header(_ text: String) -> some View {
        Text(text).font(.footnote.weight(.medium)).foregroundStyle(Color.muted)
    }

    private func state(_ a: AI) -> ConnectDesign.Phase { ai == a ? phase : connected.contains(a) ? .connected : .rest }
    private func lit(_ a: AI) -> Bool { ai == a && (pressed || phase == .waiting) }
    /// Nothing dims: every other AI stays there to press, during a wait and after a connection.
    private func dim(_ a: AI) -> Bool { false }

    private func detail(_ a: AI) -> String {
        switch state(a) {
        case .waiting: ConnectV3.waiting(a, claudeCLI: claudeCLI)
        case .connected: "Connected"
        case .failed: ConnectV3.failed(a)
        default: ConnectV3.line(a)
        }
    }

    @ViewBuilder private func trailing(_ a: AI, size: CGFloat) -> some View {
        switch state(a) {
        case .waiting: ProgressView().controlSize(.small)
        case .connected: Image(systemName: "checkmark.circle.fill").font(.system(size: size, weight: .semibold)).foregroundStyle(.white, .green)
        case .failed: Image(systemName: "exclamationmark.circle.fill").font(.system(size: size, weight: .semibold)).foregroundStyle(.white, Color(red: 0.86, green: 0.33, blue: 0.24))
        default: Image(systemName: "chevron.right").font(.caption.weight(.semibold)).foregroundStyle(.tertiary)
        }
    }

    private func big(_ a: AI) -> some View {
        let shape = RoundedRectangle(cornerRadius: Big.radius, style: .continuous)
        let words = VStack(alignment: .leading, spacing: 2) {
            Text(a.title).font(Big.title).foregroundStyle(Color.ink)
            Text(detail(a)).font(Big.detail).foregroundStyle(state(a) == .rest ? Color.muted : Color.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        return Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 8) {
                    HStack { ConnectDesign.Mark(ai: a, size: Big.mark); Spacer(); trailing(a, size: Big.check) }
                    words
                }
            } else {
                HStack(spacing: 12) {
                    ConnectDesign.Mark(ai: a, size: Big.mark)
                    words
                    Spacer(minLength: 8)
                    trailing(a, size: Big.check)
                }
            }
        }
        .padding(.horizontal, Big.padding)
        .padding(.vertical, Big.rowPadding)
        .frame(maxWidth: .infinity, minHeight: Big.height, alignment: .leading)
        .background(lit(a) ? Color.amberSoft : Color(Palette.field), in: shape)
        .overlay(shape.strokeBorder(lit(a) ? Color(Palette.amber) : Color(Palette.fieldHairline), lineWidth: lit(a) ? 1.5 : 1))
        .scaleEffect(pressed && ai == a ? 0.985 : 1)
        .opacity(dim(a) ? 0.45 : 1)
    }

    private func small(_ a: AI) -> some View {
        let words = VStack(alignment: .leading, spacing: 1) {
            Text(a.title).font(Small.title).foregroundStyle(Color.ink)
            Text(detail(a)).font(Small.detail).foregroundStyle(state(a) == .rest ? Color.muted : Color.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        return Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 6) {
                    HStack { ConnectDesign.Mark(ai: a, size: Small.mark); Spacer(); trailing(a, size: Small.check) }
                    words
                }
            } else {
                HStack(spacing: 10) {
                    ConnectDesign.Mark(ai: a, size: Small.mark)
                    words
                    Spacer(minLength: 8)
                    trailing(a, size: Small.check)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, Small.pad)
        .frame(maxWidth: .infinity, minHeight: Small.height, alignment: .leading)
        .background(lit(a) ? Color.amberSoft : .clear)
        .opacity(dim(a) ? 0.45 : 1)
    }

    enum Big {
        #if os(macOS)
        static let title = Font.system(size: 14, weight: .semibold), detail = Font.system(size: 12)
        static let gap: CGFloat = 8, radius: CGFloat = 10, padding: CGFloat = 12, rowPadding: CGFloat = 10
        static let height: CGFloat = 58, mark: CGFloat = 36, check: CGFloat = 16
        #else
        static let title = Font.body.weight(.semibold), detail = Font.subheadline
        static let gap: CGFloat = 10, radius: CGFloat = 14, padding: CGFloat = 16, rowPadding: CGFloat = 12
        static let height: CGFloat = 70, mark: CGFloat = 42, check: CGFloat = 20
        #endif
    }

    enum Small {
        #if os(macOS)
        static let title = Font.system(size: 12, weight: .semibold), detail = Font.system(size: 11)
        static let mark: CGFloat = 22, pad: CGFloat = 6, height: CGFloat = 38, check: CGFloat = 13
        #else
        static let title = Font.subheadline.weight(.semibold), detail = Font.footnote
        static let mark: CGFloat = 28, pad: CGFloat = 8, height: CGFloat = 50, check: CGFloat = 17
        #endif
    }
}

/// The first-run step around the v3 choices (the same frame as A/B/C: Mac card, iPhone page).
struct ConnectV3Screen: View {
    typealias AI = ConnectDesign.AI
    var found: [AI]
    var ai: AI? = nil
    var phase: ConnectDesign.Phase = .rest
    var pressed = false
    /// Connected before the one in progress.
    var connected: [AI] = []
    var claudeCLI = false

    private var done: [AI] { connected + (phase == .connected ? [ai].compactMap { $0 } : []) }

    var body: some View {
        ConnectV3Frame(next: done.isEmpty ? nil : "Continue") {
            ConnectV3Choices(found: found, ai: phase == .connected ? nil : ai, phase: phase == .connected ? .rest : phase,
                             pressed: pressed, connected: done, claudeCLI: claudeCLI)
        }
    }
}

/// The later "Connect an AI" sheet (sidebar card, Settings): the same choices; Done once something
/// is connected, which closes it.
struct ConnectV3Sheet: View {
    typealias AI = ConnectDesign.AI
    var found: [AI]
    var connected: [AI] = []

    var body: some View {
        #if os(macOS)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("Connect an AI").font(ConnectDesign.Metrics.sheetTitle).tracking(-0.3).foregroundStyle(Color.ink)
                Spacer()
                if connected.isEmpty {
                    Image(systemName: "xmark").font(.system(size: 12, weight: .bold)).foregroundStyle(Color.muted)
                        .frame(width: 26, height: 26).background(.fill.tertiary, in: .circle)
                }
            }
            Text(ConnectDesign.line).font(.system(size: 13)).foregroundStyle(Color.muted).padding(.top, 6).padding(.bottom, 16)
            ConnectV3Choices(found: found, connected: connected)
            VStack(spacing: 6) {
                if !connected.isEmpty { ConnectDesign.Primary(title: "Done") }
                ConnectDesign.Quiet(title: ConnectDesign.trouble)
            }
            .padding(.top, 16)
        }
        .padding(28)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(Palette.sheetGround))
        #else
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(ConnectDesign.line).foregroundStyle(Color.muted)
                    ConnectV3Choices(found: found, connected: connected)
                    ConnectDesign.Quiet(title: ConnectDesign.trouble).frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .safeAreaInset(edge: .bottom) {
                if !connected.isEmpty { ConnectDesign.Primary(title: "Done").padding(.horizontal, 20).padding(.bottom, 8) }
            }
            .background(Color(Palette.sheetGround))
            .navigationTitle("Connect an AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { if connected.isEmpty { ToolbarItem(placement: .cancellationAction) { Button("Close") {}.foregroundStyle(Color.muted) } } }
        }
        #endif
    }
}

/// The step's frame: Back and progress, the title and why, the content, and the quiet foot.
struct ConnectV3Frame<Content: View>: View {
    /// The one orange button at the foot once something is connected (Continue); before that only
    /// Skip for now.
    var next: String? = nil
    @ViewBuilder let content: Content

    private var heading: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ConnectDesign.title).font(ConnectDesign.Metrics.title).tracking(-0.4).foregroundStyle(Color.ink)
            Text(ConnectDesign.line).font(ConnectDesign.Metrics.line).foregroundStyle(Color.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var foot: some View {
        VStack(spacing: 6) {
            if let next { ConnectDesign.Primary(title: next) }
            HStack(spacing: 28) {
                if next == nil { ConnectDesign.Quiet(title: ConnectDesign.skip) }
                ConnectDesign.Quiet(title: ConnectDesign.trouble)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var progress: some View {
        HStack(spacing: 4) {
            ForEach(0..<4) { i in Capsule().fill(i < 3 ? AnyShapeStyle(.tint) : AnyShapeStyle(Color.line)).frame(height: 4) }
        }
        .frame(width: 120)
    }

    var body: some View {
        #if os(macOS)
        CardLayout {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Label("Back", systemImage: "chevron.left").font(.subheadline.weight(.semibold)).foregroundStyle(Color.muted)
                    Spacer()
                    progress
                }
                .frame(height: 24)
                VStack(alignment: .leading, spacing: 18) {
                    heading
                    content
                }
                .padding(.top, 20)
                Spacer(minLength: 8)
                foot
            }
            .padding(.horizontal, 44)
            .padding(.top, 26)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        #else
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                progress.padding(.top, 8)
                heading
                content
            }
            .padding(.horizontal, 24)
            .padding(.top, 12)
            .padding(.bottom, 12)
        }
        .safeAreaInset(edge: .bottom) { foot.padding(.horizontal, 24).background { Backdrop() } }
        .background { Backdrop() }
        #endif
    }
}

// MARK: - v3 journeys: the other side, drawn

/// A drawn browser around a drawn page, for the storyboard frames we can't capture yet (pages
/// behind someone's sign-in). Plain on purpose: it shows where the person is and what they press.
struct JourneyBrowser<Page: View>: View {
    let address: String
    var tab: String = ""
    @ViewBuilder let page: Page

    var body: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                HStack(spacing: 6) { ForEach([Color.red, .yellow, .green], id: \.self) { Circle().fill($0.opacity(0.8)).frame(width: 11, height: 11) } }
                Text(tab).font(.system(size: 11, weight: .medium)).foregroundStyle(.secondary)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Color.primary.opacity(0.06), in: .rect(cornerRadius: 7))
                Spacer()
            }
            .padding(.horizontal, 12).padding(.top, 10).padding(.bottom, 6)
            HStack(spacing: 6) {
                Image(systemName: "lock.fill").font(.system(size: 10)).foregroundStyle(.secondary)
                Text(address).font(.system(size: 12)).foregroundStyle(.primary)
                Spacer()
            }
            .padding(.horizontal, 12).frame(height: 28)
            .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
            .padding(.horizontal, 12).padding(.bottom, 8)
            Divider()
            page.frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color(nsColor: .windowBackgroundColor))
        #else
        VStack(spacing: 0) {
            page.frame(maxWidth: .infinity, maxHeight: .infinity)
            HStack(spacing: 6) {
                Image(systemName: "lock.fill").font(.caption2).foregroundStyle(.secondary)
                Text(address).font(.footnote)
            }
            .frame(maxWidth: .infinity, minHeight: 40)
            .background(.regularMaterial, in: .capsule)
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 26)
        }
        .background(Color(uiColor: .systemBackground))
        #endif
    }
}

/// The orange ring that marks what the person presses in a drawn frame.
struct PressHere: ViewModifier {
    func body(content: Content) -> some View {
        content.overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).stroke(Color(Palette.amber), lineWidth: 3).padding(-5))
    }
}

extension View { func pressHere() -> some View { modifier(PressHere()) } }

/// Drawn pages of the other side. Words are what the person needs to find; the real captures
/// replace these tonight.
enum JourneyPages {
    static func block(_ w: CGFloat, _ h: CGFloat = 10) -> some View {
        RoundedRectangle(cornerRadius: 4).fill(Color.primary.opacity(0.08)).frame(width: w, height: h)
    }

    static func button(_ title: String, dark: Bool = true) -> some View {
        Text(title).font(.system(size: 14, weight: .semibold)).foregroundStyle(dark ? Color.white : Color.primary)
            .padding(.horizontal, 18).padding(.vertical, 9)
            .background(dark ? Color.black : Color.primary.opacity(0.08), in: .capsule)
    }

    static func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
            Text(value).font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.15)))
        }
    }

    /// chatgpt.com: the place to add an app, with the add button.
    static var chatgptAdd: some View {
        HStack(alignment: .top, spacing: 0) {
            VStack(alignment: .leading, spacing: 12) { ForEach(0..<7, id: \.self) { _ in block(110) } }
                .padding(18).frame(width: 170, alignment: .leading).frame(maxHeight: .infinity, alignment: .top)
                .background(Color.primary.opacity(0.03))
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("Apps").font(.system(size: 22, weight: .semibold))
                    Spacer()
                    button("+  Add", dark: false).pressHere()
                }
                ForEach(0..<4, id: \.self) { _ in HStack(spacing: 10) { block(32, 32); VStack(alignment: .leading, spacing: 6) { block(120); block(220, 8) } } }
            }
            .padding(28)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
    }

    /// chatgpt.com: the add form, the link already pasted.
    static var chatgptForm: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New app").font(.system(size: 18, weight: .semibold))
            field("Name", "Pinto Notes")
            field("Address", "https://mcp.pintonotes.com")
            HStack(spacing: 8) {
                Image(systemName: "checkmark.square.fill").foregroundStyle(.primary)
                Text("I understand and want to continue").font(.system(size: 12))
            }
            HStack { Spacer(); button("Create").pressHere() }
        }
        .padding(24)
        .frame(width: 380)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color(white: 0.5).opacity(0.06)))
        .background(RoundedRectangle(cornerRadius: 16).strokeBorder(Color.primary.opacity(0.1)))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.18))
    }

    /// The AI's own page, after: Pinto Notes is on its list.
    static func connected(_ ai: String) -> some View {
        VStack(spacing: 14) {
            HStack(spacing: 12) {
                AppMark(size: 44)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Pinto Notes").font(.system(size: 16, weight: .semibold))
                    HStack(spacing: 5) { Image(systemName: "checkmark.circle.fill").foregroundStyle(.green); Text("Connected").font(.system(size: 12)).foregroundStyle(.secondary) }
                }
                Spacer()
            }
            .padding(16)
            .background(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.12)))
            .frame(width: 340)
            Text("Ask \(ai) about your notes.").font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Claude's directory entry for Pinto Notes, with its Connect.
    static var claudeListing: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                AppMark(size: 56)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Pinto Notes").font(.system(size: 20, weight: .semibold))
                    Text("Notes your AI can read and write").font(.system(size: 13)).foregroundStyle(.secondary)
                }
                Spacer()
                Text("Connect").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 18).padding(.vertical, 9)
                    .background(Color(red: 0.80, green: 0.47, blue: 0.36), in: .rect(cornerRadius: 8))
                    .pressHere()
            }
            block(420); block(360); block(390)
        }
        .padding(28)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .padding(.top, 30)
    }

    /// Our own page, as designed: it opens Pinto Notes at once. Today's page leads with signing in
    /// (v3/real/connect-page-*.png); on a device with Pinto Notes it should lead with opening it.
    static func ourPage(for ai: String, iphone: Bool = false) -> some View {
        VStack(spacing: 18) {
            AppMark(size: 56)
            Text("Opening Pinto Notes\u{2026}").font(.system(size: 22, weight: .bold)).foregroundStyle(Color.ink)
            Text("Choose Allow there to give \(ai) your notes.").font(.system(size: 14)).foregroundStyle(Color.muted)
            Text("Open Pinto Notes").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                .padding(.horizontal, 22).padding(.vertical, 10)
                .background(Color(Palette.amberButton), in: .capsule)
            Text("Not on this \(iphone ? "iPhone" : "Mac")? Sign in instead").font(.system(size: 12)).foregroundStyle(Color.muted)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(red: 1, green: 0.95, blue: 0.89))
        .environment(\.colorScheme, .light)
    }

    /// The browser's own question before it opens an app (Chrome, the first time).
    static var openAppAsk: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Open Pinto Notes?").font(.system(size: 14, weight: .semibold))
            Text("pintonotes.com wants to open this application.").font(.system(size: 12)).foregroundStyle(.secondary)
            HStack(spacing: 6) { Image(systemName: "checkmark.square.fill"); Text("Always allow pintonotes.com to open Pinto Notes").font(.system(size: 11)) }
            HStack {
                Spacer()
                button("Cancel", dark: false)
                Text("Open Pinto Notes").font(.system(size: 14, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 9).background(Color.blue, in: .capsule).pressHere()
            }
        }
        .padding(18).frame(width: 380)
        .background(.background, in: .rect(cornerRadius: 12))
        .shadow(radius: 20, y: 6)
    }
}

/// A frame with the Pinto Notes window behind a sheet (the Allow sheet arrives over the app).
struct JourneyOverApp<Sheet: View>: View {
    @ViewBuilder let sheet: Sheet
    var body: some View {
        ZStack {
            Backdrop()
            Color.black.opacity(0.18)
            sheet
                .background(Color(Palette.sheetGround), in: .rect(cornerRadius: 14, style: .continuous))
                .shadow(radius: 24, y: 8)
        }
    }
}
