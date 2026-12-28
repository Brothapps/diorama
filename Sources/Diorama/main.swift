import AppKit
import SwiftUI

let args = Array(CommandLine.arguments.dropFirst())
/// Self-tests stay beneath every other window and never take the keyboard.
let quiet = Model.testing
let under = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)

/// The self-tests click on it, and a click would take the keyboard from the app somebody is typing in.
final class Panel: NSPanel { override var canBecomeKey: Bool { !quiet }; override func cancelOperation(_ s: Any?) { (NSApp.delegate as? AppDelegate)?.closePanel() } }
final class Host<V: View>: NSHostingView<V> { override func acceptsFirstMouse(for e: NSEvent?) -> Bool { true } }

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var model: Model!, window: NSWindow!, panel: Panel!, item: NSStatusItem!, outside: Any?, tests: SelfTest?
    let back = Color(red: 0.065, green: 0.07, blue: 0.11)
    func applicationDidFinishLaunching(_ n: Notification) {
        let fm = FileManager.default
        if quiet, args.count > 1 { let d = URL(fileURLWithPath: args[1]); model = Model(desk: d.appendingPathComponent("Escriptori"), support: d.appendingPathComponent("support"), store: UserDefaults(suiteName: "app.panorama.diorama.selftest")!) }
        else { model = Model(desk: fm.urls(for: .desktopDirectory, in: .userDomainMask)[0], support: fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Diorama"), store: .standard) }
        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 440, height: 560), styleMask: [.titled, .closable, .miniaturizable, .fullSizeContentView], backing: .buffered, defer: false)
        Updates.shared.start(window)
        window.title = "Diorama"; window.titlebarAppearsTransparent = true; window.titleVisibility = .hidden; window.isReleasedWhenClosed = false; window.isMovableByWindowBackground = true; window.backgroundColor = NSColor(back); window.delegate = self
        let h = Host(rootView: MainView(m: model).padding(.top, 14)); h.sizingOptions = [.preferredContentSize, .minSize, .maxSize, .intrinsicContentSize]; h.safeAreaRegions = []; window.contentView = h; window.setContentSize(h.fittingSize); window.center()
        panel = Panel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .popUpMenu; panel.isOpaque = false; panel.backgroundColor = .clear; panel.hasShadow = true; panel.hidesOnDeactivate = false; panel.isReleasedWhenClosed = false; panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        let ph = Host(rootView: BarView(m: model, back: back, window: { [weak self] in self?.closePanel(); self?.showWindow() }, close: { [weak self] in self?.closePanel() }, resized: { [weak self] in self?.place($0) })); ph.sizingOptions = [.intrinsicContentSize]; panel.contentView = ph
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength); item.button?.image = Self.icon(); item.button?.toolTip = "Diorama"; item.button?.setAccessibilityLabel("Diorama"); item.button?.target = self; item.button?.action = #selector(togglePanel); item.button?.sendAction(on: [.leftMouseDown, .rightMouseDown])
        menu()
        if quiet { window.level = under; window.collectionBehavior = [.stationary, .ignoresCycle]; window.orderBack(nil); if args.contains("--bench") { Task { await Bench.run(self, args[1]) } } else { tests = SelfTest(self, args); tests?.run() } } else { showWindow() }
    }
    func showWindow() { model.reload(); if quiet { window.orderBack(nil); return }; NSApp.setActivationPolicy(.regular); if window.isMiniaturized { window.deminiaturize(nil) }; window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true) }
    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }
    /// Without a window the app leaves the Dock and stays in the menu bar.
    private func leaveDock() { DispatchQueue.main.async { [weak self] in if let w = self?.window, !w.isVisible, !w.isMiniaturized { NSApp.setActivationPolicy(.accessory) } } }
    func windowWillClose(_ n: Notification) { leaveDock() }
    /// ⌘Q in the window asks first. With only the menu bar icon left, it quits straight away, like the button there.
    @objc func askQuit() {
        guard NSApp.modalWindow == nil else { return }; guard window.isVisible || window.isMiniaturized else { NSApp.terminate(nil); return }; closePanel()
        let a = NSAlert(); a.messageText = L("Vols sortir de Diorama?"); a.informativeText = L("Si només tanques la finestra, Diorama continua a la barra de menús."); a.addButton(withTitle: L("Surt de Diorama")); a.addButton(withTitle: L("Cancel·la")); NSApp.activate()
        if a.runModal() == .alertFirstButtonReturn { NSApp.terminate(nil) }
    }
    func applicationShouldHandleReopen(_ s: NSApplication, hasVisibleWindows v: Bool) -> Bool { showWindow(); return true }

    @objc func togglePanel() {
        if panel.isVisible { closePanel(); return }
        model.reload(); panel.contentView?.layoutSubtreeIfNeeded(); place(panel.contentView?.fittingSize ?? .zero)
        if quiet { panel.level = under; panel.orderBack(nil); return }
        panel.makeKeyAndOrderFront(nil); item.button?.highlight(true)
        outside = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in MainActor.assumeIsolated { self?.closePanel() } }
    }
    func closePanel() { panel.orderOut(nil); item.button?.highlight(false); if let o = outside { NSEvent.removeMonitor(o); outside = nil } }
    private func place(_ s: CGSize) {
        guard s.width > 1, let b = item?.button, let w = b.window, let sc = (w.screen ?? NSScreen.main)?.visibleFrame else { return }
        let r = w.convertToScreen(b.convert(b.bounds, to: nil)); panel.setFrame(NSRect(x: min(sc.maxX - s.width - 8, max(sc.minX + 8, r.midX - s.width / 2)), y: min(r.minY, sc.maxY) - s.height - 6, width: s.width, height: s.height), display: true); panel.invalidateShadow()
    }
    /// Three little sheets, in the colours of the boxes.
    static func icon() -> NSImage {
        let i = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
            for (x, y, a, k) in [(5.8, 9.6, 12.0, Kind.images), (13.8, 9.8, -12.0, Kind.captures), (9.9, 8.0, 0.0, Kind.documents)] as [(CGFloat, CGFloat, CGFloat, Kind)] {
                NSGraphicsContext.saveGraphicsState(); let t = NSAffineTransform(); t.translateX(by: x, yBy: y); t.rotate(byDegrees: a); t.concat()
                let p = NSBezierPath(roundedRect: NSRect(x: -4.2, y: -5.6, width: 8.4, height: 11.2), xRadius: 2, yRadius: 2); NSColor(k.color).setFill(); p.fill(); NSColor.white.withAlphaComponent(0.75).setStroke(); p.lineWidth = 0.7; p.stroke(); NSGraphicsContext.restoreGraphicsState()
            }
            return true
        }
        i.isTemplate = false; return i
    }
    @objc func tidy() { model.tidy() }
    @objc func undo() { model.undo() }
    @objc func openBox() { model.openBox() }
    private func menu() {
        let main = NSMenu(); func add(_ t: String, _ it: [NSMenuItem]) { let i = NSMenuItem(), s = NSMenu(title: t); it.forEach(s.addItem); i.submenu = s; main.addItem(i) }
        func mk(_ t: String, _ a: Selector, _ k: String, _ mine: Bool = false) -> NSMenuItem { let i = NSMenuItem(title: t, action: a, keyEquivalent: k); if mine { i.target = self }; return i }
        add("Diorama", [Links.shared.aboutItem] + Updates.shared.items + [.separator(), mk(L("Amaga Diorama"), #selector(NSApplication.hide(_:)), "h"), mk(L("Surt de Diorama"), #selector(askQuit), "q", true)])
        add(L("Escriptori"), [mk(L("Endreça"), #selector(tidy), "e", true), mk(L("Desfés"), #selector(undo), "z", true), mk(L("Obre la carpeta Diorama"), #selector(openBox), "o", true)])
        add(L("Idioma"), LanguageMenu.shared.items); add(L("Finestra"), [mk(L("Tanca"), #selector(NSWindow.performClose(_:)), "w"), mk(L("Minimitza"), #selector(NSWindow.performMiniaturize(_:)), "m")]); add(L("Ajuda"), Links.shared.items); NSApp.mainMenu = main
    }
}

struct BarView: View {
    @ObservedObject var m: Model; let back: Color, window: () -> Void, close: () -> Void, resized: (CGSize) -> Void
    var body: some View {
        VStack(spacing: 0) {
            MainView(m: m, prefix: "bar-")
            LinksRow(done: close).padding(.horizontal, 18).padding(.bottom, 10)
            HStack { Button("Obre la finestra", action: window).spot("bar-window"); Spacer(); Button("Surt de Diorama") { NSApp.terminate(nil) } }.buttonStyle(.plain).font(.system(size: 12.5)).foregroundStyle(.white.opacity(0.75)).padding(.horizontal, 18).padding(.bottom, 14)
        }.background(back, in: RoundedRectangle(cornerRadius: 16, style: .continuous)).overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.white.opacity(0.14)).allowsHitTesting(false)).onGeometryChange(for: CGSize.self) { $0.size } action: { resized($0) }
    }
}
let app = NSApplication.shared; app.setActivationPolicy(quiet ? .accessory : .regular)
let delegate = MainActor.assumeIsolated { AppDelegate() }
app.delegate = delegate; app.run()
