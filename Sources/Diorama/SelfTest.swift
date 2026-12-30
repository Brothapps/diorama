import AppKit

/// `Diorama --selftest <empty folder>`: fills a pretend desktop inside that folder, then tidies and undoes it with real mouse events.
@MainActor final class SelfTest {
    let d: AppDelegate, root: URL, desk: URL; init(_ d: AppDelegate, _ a: [String]) { self.d = d; root = URL(fileURLWithPath: a.count > 1 ? a[1] : "/nonexistent"); desk = root.appendingPathComponent("Escriptori") }
    private func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    private func check(_ ok: Bool, _ s: String) { print((ok ? "PASS " : "FAIL ") + s); fflush(stdout) }
    private func snap(_ w: NSWindow, _ n: String) { if let i = CGWindowListCreateImage(.null, .optionIncludingWindow, CGWindowID(w.windowNumber), [.boundsIgnoreFraming, .bestResolution]) { try? NSBitmapImageRep(cgImage: i).representation(using: .png, properties: [:])!.write(to: root.appendingPathComponent(n + ".png")) } }
    private func press(_ n: String, _ w: NSWindow) async {
        guard let r = Spots.at[n], let h = w.contentView else { check(false, "\(n) is on screen"); return }
        let p = h.convert(NSPoint(x: r.midX, y: h.isFlipped ? r.midY : h.bounds.height - r.midY), to: nil)
        for t in [NSEvent.EventType.leftMouseDown, .leftMouseUp] { NSApp.postEvent(NSEvent.mouseEvent(with: t, location: p, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: w.windowNumber, context: nil, eventNumber: 1, clickCount: 1, pressure: 1)!, atStart: false); await wait(0.06) }
        await wait(0.3)
    }
    /// Every file below the desktop: path → content
    private func state() -> [String: String] { var o: [String: String] = [:]; for f in FileManager.default.subpaths(atPath: desk.path) ?? [] where !f.hasSuffix(".DS_Store") { let u = desk.appendingPathComponent(f); var dir: ObjCBool = false; FileManager.default.fileExists(atPath: u.path, isDirectory: &dir); o[f] = dir.boolValue ? "/" : (try? String(contentsOf: u, encoding: .utf8)) ?? "?" }; return o }
    private func put(_ n: String, _ s: String? = nil) { try? (s ?? n).write(to: desk.appendingPathComponent(n), atomically: true, encoding: .utf8) }
    private func settle() async { var k = 0; await wait(0.3); while d.model.busy && k < 60 { await wait(0.1); k += 1 }; await wait(0.6) }

    /// `updates` at the end: asks the real GitHub, and a place where nobody answers.
    private func updates() async {
        let u = Updates.shared, real = u.source, store = UserDefaults.standard, was = store.object(forKey: "updates.version"); var said = ""; await wait(1); u.answer = { a in said = a.messageText; return .alertSecondButtonReturn }
        u.source = URL(string: "http://127.0.0.1:9/")!; u.pretend = "1.0.0"; await u.lookNow(); check(said == L("No s'ha pogut preguntar a GitHub si hi ha una versió nova.") && u.version == nil, "without connection it says so: \(said)")
        u.source = real; u.pretend = "999.0"; await u.lookNow(); check(said == L("Tens l'última versió") && u.version == nil, "with the latest one it says so: \(said)")
        u.pretend = "1.0.0"; u.check(); await wait(2); check(u.version == nil, "it does not ask again and again"); u.tried = nil; u.check(); var k = 0; while u.version == nil && k < 100 { await wait(0.1); k += 1 }; check(u.version != nil, "on its own it finds the one on GitHub: \(u.version ?? "-")")
        await u.lookNow(); check(said == L("Hi ha una versió nova de Diorama."), "and says so when asked: \(said)"); let i = NSMenuItem(title: "", action: nil, keyEquivalent: ""); _ = u.validateMenuItem(i); check(i.title == L("Baixa la versió \(u.version ?? "")"), "the menu offers it: \(i.title)")
        check(d.window.titlebarAccessoryViewControllers.count == 1, "one button, however many times it looks"); store.set(was, forKey: "updates.version")
    }
    func run() { Task { @MainActor in
        check(Updates.newer("1.0.10", than: "1.0.9") && !Updates.newer("1.0.2", than: "1.0.2") && !Updates.newer("1.0.1", than: "1.0.2") && !Updates.newer("x", than: "1"), "only a higher number is a new version")
        if args.contains("updates") { await updates(); exit(0) }
        do { let d = "app.panorama.selftest.language"; LanguageMenu.choose("ja", d); let ja = LanguageMenu.chosen(d); LanguageMenu.choose(nil, d); check(ja == "ja" && LanguageMenu.chosen(d) == nil, "the chosen language is kept, and forgotten when asked") }
        let fm = FileManager.default, m = d.model!, w = d.window!
        let watch = NotificationCenter.default.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { _ in print("FAIL took the focus") }; defer { _ = watch }
        // A panel can take the keyboard without its app ever becoming active
        let keys = NotificationCenter.default.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main) { _ in print("FAIL took the keyboard") }; defer { _ = keys }
        guard fm.fileExists(atPath: desk.path), state().isEmpty else { print("Give me a folder holding an empty «Escriptori»"); exit(1) }
        await wait(0.8); check(m.items.isEmpty && !m.denied, "an empty desktop is clean"); snap(w, "0-buit")
        for i in 1...9 { put("Captura de pantalla 2026-12-\(10 + i) a les 10.3\(i).png") }
        for n in ["platja.jpg", "gat.heic", "logo.svg", "video.mp4", "reunió.m4a", "Pressupost.pdf", "notes.txt", "llista.csv", "carta.docx", "app.swift", "dades.json", "instal·la.dmg", "fotos.zip", "sense extensió", "estrany.xyz", ".amagat", "baixant.crdownload"] { put(n) }
        for i in 1...6 { put("foto \(i).png") }
        try? fm.createDirectory(at: desk.appendingPathComponent("Projecte"), withIntermediateDirectories: true); put("Projecte/dins.txt"); try? fm.createSymbolicLink(at: desk.appendingPathComponent("drecera"), withDestinationURL: desk.appendingPathComponent("Projecte"))
        await wait(1.2); let start = state(); check(m.items.count == 30, "new files show up by themselves (\(m.items.count))"); check(m.folders == 1, "folders are counted, not touched"); snap(w, "1-ple")
        await press("box\(Kind.archives.rawValue)", w); check(m.spared == [.archives] && m.going.count == 28, "a box can be spared"); snap(w, "2-sense-arxius"); await press("box\(Kind.archives.rawValue)", w); check(m.spared.isEmpty, "and taken back")
        await press("tidy", w); await wait(0.15); snap(w, "3-volant"); await settle(); snap(w, "4-net")
        let now = state(); check(m.items.isEmpty && m.last?.moves.count == 30, "everything loose is put away")
        check(now["Diorama/\(Kind.captures.label)/Captura de pantalla 2026-12-11 a les 10.31.png"] != nil && now["Diorama/\(Kind.documents.label)/Pressupost.pdf"] != nil && now["Diorama/\(Kind.images.label)/gat.heic"] != nil && now["Diorama/\(Kind.other.label)/estrany.xyz"] != nil, "each in its box")
        check(now["Projecte/dins.txt"] != nil && now["drecera"] != nil && now[".amagat"] != nil && now["baixant.crdownload"] != nil, "folders, aliases, hidden files and downloads stay")
        check(Set(now.values.filter { $0 != "/" }) == Set(start.values.filter { $0 != "/" }), "no content lost")
        await press("undo", w); await settle(); check(state() == start, "undo leaves it exactly as it was"); snap(w, "5-desfet")
        await press("tidy", w); await settle(); put("platja.jpg", "una altra"); put("notes.txt", "noves"); await wait(1); await press("tidy", w); await settle()
        let two = state(); check(two["Diorama/\(Kind.images.label)/platja.jpg"] == "platja.jpg" && two["Diorama/\(Kind.images.label)/platja 2.jpg"] == "una altra" && two["Diorama/\(Kind.documents.label)/notes 2.txt"] == "noves", "same name: both are kept")
        put("platja.jpg", "ocupa el lloc"); await wait(1); await press("undo", w); await settle(); let three = state(); check(three["platja.jpg"] == "ocupa el lloc" && three["platja 2.jpg"] == "una altra", "undo never overwrites")
        await press("undo", w); await settle(); check(state()["platja 3.jpg"] == "platja.jpg" && state()["Diorama"] == nil, "a second undo goes further back and clears its empty boxes")
        d.togglePanel(); await wait(0.6); snap(d.panel, "6-barra"); check(d.panel.isVisible, "the menu bar icon opens the panel"); await press("bar-tidy", d.panel); await settle(); check(m.items.isEmpty, "tidy from the menu bar"); snap(d.panel, "7-barra-net"); await press("bar-undo", d.panel); await settle(); check(m.items.count == 33, "undo from the menu bar (\(m.items.count))"); d.closePanel()
        let n = m.items.count; await press("auto", w); await settle(); check(m.auto && m.items.count == n, "keep it tidy: today's files wait a day"); await press("auto", w); check(!m.auto, "and can be switched off")
        w.performClose(nil); await wait(0.4); check(!w.isVisible, "closing the window keeps the app"); d.togglePanel(); await wait(0.4); await press("bar-window", d.panel); await wait(0.4); check(w.isVisible, "and it opens again")
        UserDefaults.standard.removePersistentDomain(forName: "app.panorama.diorama.selftest"); exit(0)
    } }
}
