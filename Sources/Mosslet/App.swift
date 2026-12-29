import AppKit
import Combine
import PetLife
import SwiftUI

final class CornerPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}
private final class DragSurface: NSView {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
}
struct DragHandle: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { DragSurface() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}
@MainActor
final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate {
    private var garden: Garden?
    private var home: CornerPanel?
    private var book: NSWindow?
    private var awake = true, screenAwake = true, sessionActive = true
    private var errorSubscription: AnyCancellable?
    func applicationDidFinishLaunching(_ notification: Notification) {
        do { garden = try Garden() } catch {
            let alert = NSAlert()
            alert.messageText = gameText("Mosslet couldn’t open", "เปิด Mosslet ไม่ได้")
            alert.informativeText = error.localizedDescription
            alert.runModal()
            NSApp.terminate(nil)
            return
        }
        guard let garden else { return }
        let panel = CornerPanel(
            contentRect: NSRect(x: 0, y: 0, width: 270, height: 185),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.title = homeTitle
        panel.level = .floating
        panel.isFloatingPanel = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = true
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.contentView = NSHostingView(
            rootView: HomeView(
                garden: garden, book: { [weak self] in self?.showBook($0) }, hide: { [weak self] in self?.hideHome() }))
        if let screen = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(NSPoint(x: screen.maxX - 286, y: screen.minY + 16))
        }
        panel.setFrameAutosaveName("MossletCorner")
        home = panel
        let workspace = NSWorkspace.shared.notificationCenter
        for (event, selector) in [
            (NSWorkspace.willSleepNotification, #selector(systemSleeps)),
            (NSWorkspace.didWakeNotification, #selector(systemWakes)),
            (NSWorkspace.screensDidSleepNotification, #selector(screenSleeps)),
            (NSWorkspace.screensDidWakeNotification, #selector(screenWakes)),
            (NSWorkspace.sessionDidResignActiveNotification, #selector(sessionLeaves)),
            (NSWorkspace.sessionDidBecomeActiveNotification, #selector(sessionReturns)),
            (NSWorkspace.accessibilityDisplayOptionsDidChangeNotification, #selector(motionChanged)),
        ] {
            workspace.addObserver(self, selector: selector, name: event, object: nil)
        }
        for name in [
            NSWindow.didChangeOcclusionStateNotification, NSWindow.didMiniaturizeNotification,
            NSWindow.didDeminiaturizeNotification, NSApplication.didHideNotification,
            NSApplication.didUnhideNotification,
        ] {
            NotificationCenter.default.addObserver(self, selector: #selector(checkVisibility), name: name, object: nil)
        }
        errorSubscription = garden.$problem.compactMap { $0 }.sink { [weak self] _ in
            DispatchQueue.main.async { self?.showBook() }
        }
        EnergyAudit.shared.visibility(home: false, book: false)
        if !UserDefaults.standard.bool(forKey: "homeHidden") { showHome() }
    }
    func applicationWillTerminate(_ notification: Notification) {
        EnergyAudit.shared.visibility(home: false, book: false)
    }
    private var homeTitle: String { gameText("Mosslet · Corner Home", "Mosslet · บ้านเล็ก") }
    private var bookTitle: String { gameText("Mosslet · Home and Journal", "Mosslet · บ้านและสมุดบันทึก") }

    func chooseLanguage(_ language: GameLanguage) {
        LanguageSettings.shared.language = language
        UserDefaults.standard.set(language.rawValue, forKey: "MossletLanguage")
        home?.title = homeTitle
        book?.title = bookTitle
        garden?.clearFeedback()
    }

    func showHome() {
        UserDefaults.standard.set(false, forKey: "homeHidden")
        NSApp.unhideWithoutActivation()
        home?.orderFrontRegardless()
        checkVisibility()
    }
    func hideHome() {
        UserDefaults.standard.set(true, forKey: "homeHidden")
        home?.orderOut(nil)
        checkVisibility()
    }
    func showBook(_ page: Page = .habitat) {
        guard let garden else { return }
        garden.page = page
        if book == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 610, height: 650),
                styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            window.title = bookTitle
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: JournalWindow(garden: garden))
            window.center()
            window.setFrameAutosaveName("MossletJournal")
            window.delegate = self
            book = window
        }
        if book?.isMiniaturized == true { book?.deminiaturize(nil) }
        NSApp.activate(ignoringOtherApps: true)
        book?.makeKeyAndOrderFront(nil)
        checkVisibility()
    }
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showHome()
        return true
    }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func windowWillClose(_ notification: Notification) {
        // Drop the full journal view tree when only the corner house is in use.
        if let window = notification.object as? NSWindow, window === book { book = nil }
        DispatchQueue.main.async { self.checkVisibility() }
    }
    @objc private func checkVisibility() {
        func visible(_ window: NSWindow?) -> Bool {
            guard awake, screenAwake, sessionActive, !NSApp.isHidden, let window else { return false }
            return window.isVisible && !window.isMiniaturized && window.occlusionState.contains(.visible)
        }
        garden?.visibility(home: visible(home), book: visible(book))
    }
    @objc private func systemSleeps() {
        awake = false
        checkVisibility()
    }
    @objc private func systemWakes() {
        awake = true
        checkVisibility()
    }
    @objc private func screenSleeps() {
        screenAwake = false
        checkVisibility()
    }
    @objc private func screenWakes() {
        screenAwake = true
        checkVisibility()
    }
    @objc private func sessionLeaves() {
        sessionActive = false
        checkVisibility()
    }
    @objc private func sessionReturns() {
        sessionActive = true
        checkVisibility()
    }
    @objc private func motionChanged() { garden?.motionPreferenceChanged() }
}
@main
struct MossletApp: App {
    @NSApplicationDelegateAdaptor(AppController.self) private var controller
    var body: some Scene {
        MenuBarExtra("Mosslet", systemImage: "leaf.fill") {
            Button(gameText("Show Corner Home", "แสดงบ้านเล็ก")) { controller.showHome() }
            Button(gameText("Hide Corner Home", "เก็บบ้านเล็ก")) { controller.hideHome() }
            Button(gameText("Open Home and Journal", "เปิดบ้านและสมุดบันทึก")) { controller.showBook() }
            Button(Page.explore.title) { controller.showBook(.explore) }
            Button(Page.guide.title) { controller.showBook(.guide) }
            Divider()
            Picker(
                gameText("Language", "ภาษา"),
                selection: Binding(
                    get: { LanguageSettings.shared.language },
                    set: { controller.chooseLanguage($0) }
                )
            ) {
                Text("English").tag(GameLanguage.english)
                Text("ไทย").tag(GameLanguage.thai)
            }
            .pickerStyle(.menu)
            Divider()
            Button(gameText("Quit Mosslet", "ออกจาก Mosslet")) { NSApp.terminate(nil) }.keyboardShortcut("q")
        }
    }
}
