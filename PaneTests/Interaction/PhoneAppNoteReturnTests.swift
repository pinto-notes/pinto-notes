#if os(iOS)
import SwiftData
import SwiftUI
import Testing
import UIKit
import WebKit
@testable import Pane

/// A person on iPhone 1.4 (December 2026): open a note's app, go to another note or another iPhone
/// app, come back, and the app took no touch at all (no taps, no scrolling) until Pinto was quit.
/// The real RootView at iPhone size in a window of the test host, on an in-memory library; notes
/// open the way links open them (NoteOpener) and Back pops the stack as the back button does.
@MainActor @Suite(.serialized) struct PhoneAppNoteReturnTests {
    typealias R = PhoneRenderTests

    /// An app with one big button that counts taps.
    static let html = """
    <!doctype html><style>body{margin:0;font:17px -apple-system}button{display:block;width:100%;height:600px;font-size:40px}</style>
    <button id=b onclick="this.textContent='Tapped ' + (++window.taps)">Tap me</button><p>Habits</p>
    <script>window.taps = 0</script>
    """

    /// The app's web view as the person meets it: in the window, not see-through, and a touch at
    /// its middle lands in it.
    struct Look: CustomStringConvertible {
        var count = 0, inWindow = false, alpha: CGFloat = 0, hidden = true, hit = false
        var takesTouch: Bool { inWindow && alpha > 0.01 && !hidden && hit }
        var description: String { "\(count) app web views; in the window \(inWindow), alpha \(alpha), hidden \(hidden), a touch lands in it \(hit)" }
    }

    static func look(in window: UIWindow) -> (Look, WKWebView?) {
        let views = R.all(WKWebView.self, in: window).filter { $0.accessibilityIdentifier == "notePage.web" }
        var last = Look(count: views.count)
        for web in views {
            var alpha: CGFloat = 1, hidden = false
            var v: UIView? = web
            while let x = v { alpha *= x.alpha; hidden = hidden || x.isHidden; v = x.superview }
            let mid = web.convert(CGPoint(x: web.bounds.midX, y: web.bounds.midY), to: window)
            let landed = window.hitTest(mid, with: nil).map { $0 === web || $0.isDescendant(of: web) } ?? false
            last = Look(count: views.count, inWindow: web.window === window, alpha: alpha, hidden: hidden, hit: landed)
            if last.takesTouch { return (last, web) }
        }
        return (last, nil)
    }

    static func waitTakesTouch(in window: UIWindow, seconds: Double = 10) async -> (Look, WKWebView?) {
        let end = ContinuousClock.now + .milliseconds(Int(seconds * 1000))
        var last = look(in: window)
        while ContinuousClock.now < end, !last.0.takesTouch {
            try? await Task.sleep(for: .milliseconds(50))
            window.layoutIfNeeded()
            last = look(in: window)
        }
        return last
    }

    /// A tap on the page's button, as the page gets it, and what the button then says.
    static func tap(_ web: WKWebView) async -> String {
        let r = try? await web.evaluateJavaScript("document.getElementById('b').click(); document.getElementById('b').textContent")
        return (r as? String) ?? "no answer from the page"
    }

    static func window() throws -> (UIWindow, [Note]) {
        UserDefaults.standard.removeObject(forKey: "lastScope")
        UserDefaults.standard.removeObject(forKey: "lastNote")
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let (c, notes) = try R.library(notes: 3)
        NotePageStore.shared[notes[1].id] = .init(html: html, by: "Test", at: .now)
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        window.rootViewController = UIHostingController(rootView: RootView().modelContainer(c))
        window.isHidden = false
        return (window, notes)
    }

    static func open(_ note: Note, in window: UIWindow) async {
        NoteOpener.shared.request = note.id
        await R.settle(window, seconds: 0.8)
    }

    /// Back, animated as the back button does it.
    static func back(in window: UIWindow) async throws {
        let nav = try #require(R.navigation(in: window), "a navigation stack with the note on it")
        nav.popViewController(animated: true)
        await R.settle(window, seconds: 0.8)
    }

    /// Open the app, Back to the list, open another note, Back, and open the app again: it is on
    /// screen and takes a tap. It used to show only its picture from last time, which takes none.
    @Test func appTakesTouchAfterAnotherNote() async throws {
        await PhoneScreenTurn.take()
        defer { PhoneScreenTurn.give() }
        let (window, notes) = try Self.window()
        defer { window.isHidden = true; window.rootViewController = nil; NotePageStore.shared[notes[1].id] = nil }
        await R.settle(window, seconds: 1)

        await Self.open(notes[1], in: window)
        let (first, web) = await Self.waitTakesTouch(in: window)
        #expect(first.takesTouch, "the app opened: \(first)")
        if let web { #expect(await Self.tap(web) == "Tapped 1") }

        try await Self.back(in: window)
        await Self.open(notes[2], in: window)
        #expect(R.editor(in: window)?.text.hasPrefix("Note 2") == true, "the other note opened")
        try await Self.back(in: window)
        await Self.open(notes[1], in: window)

        let (again, web2) = await Self.waitTakesTouch(in: window)
        #expect(again.takesTouch, "back in the app after another note: \(again)")
        await Self.picture(window, web2, "1-back-in-the-app")
        if let web2 { #expect(await Self.tap(web2) == "Tapped 1", "the tap reaches the page") }
        await Self.picture(window, web2, "2-after-a-tap")
    }

    /// With PANE_SHOTS set (TEST_RUNNER_PANE_SHOTS to xcodebuild), the screen as it is: the window,
    /// with the app's web view drawn in its place.
    static func picture(_ window: UIWindow, _ web: WKWebView?, _ name: String) async {
        guard let dir = ProcessInfo.processInfo.environment["PANE_SHOTS"] else { return }
        await R.settle(window, seconds: 0.3)
        let page = await withCheckedContinuation { (c: CheckedContinuation<UIImage?, Never>) in
            guard let web else { c.resume(returning: nil); return }
            web.takeSnapshot(with: nil) { image, _ in c.resume(returning: image) }
        }
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
            if let web, let page { page.draw(in: web.convert(web.bounds, to: window)) }
        }
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
        try? image.pngData()?.write(to: URL(fileURLWithPath: dir).appending(path: name + ".png"))
    }

    /// Open the app, go to another iPhone app (iOS may end the page's web process meanwhile), and
    /// come back: it takes a tap.
    @Test func appTakesTouchAfterAnotherIPhoneApp() async throws {
        await PhoneScreenTurn.take()
        defer { PhoneScreenTurn.give() }
        let (window, notes) = try Self.window()
        defer { window.isHidden = true; window.rootViewController = nil; NotePageStore.shared[notes[1].id] = nil }
        await R.settle(window, seconds: 1)

        await Self.open(notes[1], in: window)
        let (first, web) = await Self.waitTakesTouch(in: window)
        #expect(first.takesTouch, "the app opened: \(first)")
        let page = try #require(web)

        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: UIApplication.shared)
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: UIApplication.shared)
        // What iOS does to a background app's web pages when it needs the memory.
        let kill = NSSelectorFromString("_killWebContentProcess")
        if page.responds(to: kill) { page.perform(kill) }
        await R.settle(window, seconds: 0.5)
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: UIApplication.shared)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: UIApplication.shared)

        let (again, web2) = await Self.waitTakesTouch(in: window)
        #expect(again.takesTouch, "back from another iPhone app: \(again)")
        if let web2 { #expect(await Self.tap(web2) == "Tapped 1", "the tap reaches the page") }
    }
}
#endif
