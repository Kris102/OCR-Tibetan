// OCR Tibetan: drag a box on the screen, get the Tibetan text on the clipboard.
// Give it a picture's path in Terminal and it prints the text instead.
import AppKit
import WebKit

let appName = "OCR Tibetan"
let cliPicture = CommandLine.arguments.dropFirst().first { !$0.hasPrefix("-") }

struct Problem: Error { let text: String; init(_ t: String) { text = t } }

/// Serves the reading engine's files, which are all inside the app, to the hidden web view.
final class Files: NSObject, WKURLSchemeHandler {
    func webView(_ v: WKWebView, start task: WKURLSchemeTask) {
        let url = task.request.url!, name = url.lastPathComponent
        guard let f = Bundle.main.resourceURL?.appendingPathComponent("web/" + name), let d = try? Data(contentsOf: f) else {
            task.didFailWithError(URLError(.fileDoesNotExist)); return
        }
        let type = ["html": "text/html", "js": "text/javascript"][f.pathExtension] ?? "application/octet-stream"
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": type, "Content-Length": "\(d.count)", "Access-Control-Allow-Origin": "*"])!)
        task.didReceive(d); task.didFinish()
    }
    func webView(_ v: WKWebView, stop task: WKURLSchemeTask) {}
}

/// Turns a picture into text.
@MainActor final class Reader: NSObject, WKNavigationDelegate {
    private let web: WKWebView
    private var loaded: CheckedContinuation<Void, Error>?

    override init() {
        let c = WKWebViewConfiguration(); c.setURLSchemeHandler(Files(), forURLScheme: "ocr"); c.websiteDataStore = .nonPersistent()
        web = WKWebView(frame: .zero, configuration: c); super.init(); web.navigationDelegate = self
    }
    func webView(_ v: WKWebView, didFinish n: WKNavigation!) { loaded?.resume(); loaded = nil }
    func webView(_ v: WKWebView, didFail n: WKNavigation!, withError e: Error) { loaded?.resume(throwing: e); loaded = nil }
    func webView(_ v: WKWebView, didFailProvisionalNavigation n: WKNavigation!, withError e: Error) { loaded?.resume(throwing: e); loaded = nil }

    func read(_ picture: URL) async throws -> String {
        async let lines = Reader.clean(picture)
        try await withCheckedThrowingContinuation { (k: CheckedContinuation<Void, Error>) in loaded = k; web.load(URLRequest(url: URL(string: "ocr://app/index.html")!)) }
        let l = try await lines
        if l.values.allSatisfy({ $0.isEmpty }) { return "" }
        return try await web.callAsyncJavaScript("return await readTibetan(lines)", arguments: ["lines": l], contentWorld: .page) as? String ?? ""
    }

    /// Runs the picture cleaner two ways, at several sizes and margins.
    nonisolated static func clean(_ picture: URL) async throws -> [String: [String]] {
        try await withCheckedThrowingContinuation { k in
            DispatchQueue.global(qos: .userInitiated).async {
                let fm = FileManager.default, tmp = fm.temporaryDirectory.appendingPathComponent("ocr-tibetan-" + UUID().uuidString)
                var jobs: [(String, String, String)] = []
                for m in ["plain", "busy"] { for (h, p) in [("40", "12"), ("56", "12"), ("56", "20"), ("72", "12"), ("72", "20"), ("96", "12"), ("96", "20")] { jobs.append((m, h, p)) } }
                var out: [String: [String]] = [:], failed = false; let lock = NSLock()
                DispatchQueue.concurrentPerform(iterations: jobs.count) { i in
                    let (m, h, p) = jobs[i], name = "\(m)/\(h)-\(p)", dir = tmp.appendingPathComponent(name)
                    try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
                    let q = Process(); q.executableURL = Bundle.main.url(forAuxiliaryExecutable: "prep"); q.arguments = [picture.path, dir.path, "", h]
                    q.environment = ["MODE": m, "PAD": p]; q.standardOutput = FileHandle.nullDevice; q.standardError = FileHandle.nullDevice
                    let ok = (try? q.run()) != nil; if ok { q.waitUntilExit() }
                    var a: [String] = [], n = 0
                    while let d = try? Data(contentsOf: dir.appendingPathComponent("line\(n).png")) { a.append("data:image/png;base64," + d.base64EncodedString()); n += 1 }
                    lock.lock(); out[name] = a; if !ok || q.terminationStatus != 0 { failed = true }; lock.unlock()
                }
                try? fm.removeItem(at: tmp)
                if failed && out.values.allSatisfy({ $0.isEmpty }) { k.resume(throwing: Problem("That picture could not be opened.")) } else { k.resume(returning: out) }
            }
        }
    }
}

/// The small message near the bottom of the screen.
@MainActor final class Message {
    let panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
    private let title = NSTextField(labelWithString: ""), body = NSTextField(wrappingLabelWithString: "")
    init() {
        panel.level = .statusBar; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true; panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]; panel.hidesOnDeactivate = false
        let back = NSVisualEffectView(); back.material = .hudWindow; back.state = .active; back.wantsLayer = true; back.layer?.cornerRadius = 16; back.layer?.masksToBounds = true
        title.font = .systemFont(ofSize: 14, weight: .semibold); body.font = .systemFont(ofSize: 18); body.textColor = .labelColor; body.maximumNumberOfLines = 4
        body.isSelectable = false; title.alignment = .center; body.alignment = .center; body.preferredMaxLayoutWidth = 480
        let s = NSStackView(views: [title, body]); s.orientation = .vertical; s.spacing = 6; s.edgeInsets = NSEdgeInsets(top: 14, left: 22, bottom: 14, right: 22); s.translatesAutoresizingMaskIntoConstraints = false
        for v in [title, body] { v.widthAnchor.constraint(lessThanOrEqualTo: s.widthAnchor, constant: -44).isActive = true }
        back.addSubview(s); NSLayoutConstraint.activate([s.leadingAnchor.constraint(equalTo: back.leadingAnchor), s.trailingAnchor.constraint(equalTo: back.trailingAnchor), s.topAnchor.constraint(equalTo: back.topAnchor), s.bottomAnchor.constraint(equalTo: back.bottomAnchor)])
        panel.contentView = back
    }
    func show(_ t: String, _ b: String = "") {
        title.stringValue = t; body.stringValue = b; body.isHidden = b.isEmpty
        let size = panel.contentView!.fittingSize, f = (NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main)?.visibleFrame ?? .zero
        panel.setFrame(NSRect(x: f.midX - size.width / 2, y: f.minY + 90, width: size.width, height: size.height), display: true); panel.orderFrontRegardless()
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested, userInfo: [.announcement: t, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
}

@MainActor final class App: NSObject, NSApplicationDelegate {
    private var busy = false, opened: [URL] = []
    private lazy var message = Message()

    func applicationDidFinishLaunching(_ n: Notification) {
        if let p = cliPicture {
            Task {
                do { print(try await Reader().read(URL(fileURLWithPath: p))); exit(0) }
                catch { FileHandle.standardError.write(Data("\((error as? Problem)?.text ?? "\(error)")\n".utf8)); exit(1) }
            }
        } else { start() }
    }
    // pictures dropped on the app
    func application(_ a: NSApplication, open urls: [URL]) { opened += urls; if a.isRunning && !busy { start() } }
    // opened again while a message is still showing
    func applicationShouldHandleReopen(_ a: NSApplication, hasVisibleWindows v: Bool) -> Bool { if !busy { start() }; return false }

    private func start() {
        guard !busy else { return }; busy = true
        Task {
            await work(); busy = false
            if !opened.isEmpty { start(); return }
            try? await Task.sleep(nanoseconds: 3_000_000_000); if !busy { NSApp.terminate(nil) }
        }
    }

    private func work() async {
        var shot: URL?; defer { if let s = shot { try? FileManager.default.removeItem(at: s) } }
        var pictures = opened; opened = []
        if pictures.isEmpty {
            guard CGPreflightScreenCaptureAccess() || CGRequestScreenCaptureAccess() else { askForScreen(); return }
            message.panel.orderOut(nil)
            let s = FileManager.default.temporaryDirectory.appendingPathComponent("ocr-tibetan-\(UUID().uuidString).png"); shot = s
            await withCheckedContinuation { (k: CheckedContinuation<Void, Never>) in
                let q = Process(); q.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture"); q.arguments = ["-i", "-x", s.path]
                q.terminationHandler = { _ in k.resume() }; do { try q.run() } catch { q.terminationHandler = nil; k.resume() }
            }
            guard FileManager.default.fileExists(atPath: s.path) else { NSApp.terminate(nil); return } // Esc
            pictures = [s]
        }
        message.show("Reading…")
        do {
            let reader = Reader(); var all: [String] = []
            for p in pictures { let t = try await reader.read(p); if !t.isEmpty { all.append(t) } }
            let text = all.joined(separator: "\n")
            if text.isEmpty { message.show("No Tibetan text found", "Drag a box around the whole line and try again."); return }
            NSPasteboard.general.clearContents(); NSPasteboard.general.setString(text, forType: .string)
            message.show("Tibetan text copied", text)
        } catch { message.show("Something went wrong", (error as? Problem)?.text ?? "Please try again.") }
    }

    private func askForScreen() {
        NSApp.activate(ignoringOtherApps: true)
        let a = NSAlert(); a.messageText = "Let \(appName) see your screen"
        a.informativeText = "Turn on \(appName) in System Settings → Privacy & Security → Screen & System Audio Recording, then open it again.\n\nIt only looks at the box you draw, and nothing leaves your Mac."
        a.addButton(withTitle: "Open Settings"); a.addButton(withTitle: "Not Now")
        if a.runModal() == .alertFirstButtonReturn { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture")!) }
        NSApp.terminate(nil)
    }
}

let app = NSApplication.shared
let delegate = MainActor.assumeIsolated { App() }
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
