import AppKit
import UniformTypeIdentifiers

enum Kind: Int, CaseIterable, Codable, Identifiable {
    case captures, images, video, audio, documents, code, archives, other
    var id: Int { rawValue }
    var label: String { [L("Captures"), L("Imatges"), L("Vídeos"), L("Àudio"), L("Documents"), L("Codi"), L("Arxius"), L("Altres")][rawValue] }
    var icon: String { ["camera.viewfinder", "photo.fill", "film.fill", "music.note", "doc.text.fill", "chevron.left.forwardslash.chevron.right", "archivebox.fill", "square.stack.fill"][rawValue] }

    static func of(_ u: URL, package: Bool) -> Kind {
        let n = u.lastPathComponent.precomposedStringWithCanonicalMapping.lowercased(), e = u.pathExtension.lowercased()
        // macOS marks its own screenshots, whatever the language of the system
        if getxattr(u.path, "com.apple.metadata:kMDItemIsScreenCapture", nil, 0, 0, 0) > 0 { return .captures }
        if ["captura de pantalla", "captura de ", "screenshot", "screen shot", "screen recording", "gravació de pantalla", "grabación de pantalla", "capture d'écran", "capture d’écran", "enregistrement de l", "bildschirmfoto", "bildschirmaufnahme", "スクリーンショット", "画面収録", "cleanshot"].contains(where: n.hasPrefix) { return .captures }
        if ["dmg", "pkg", "zip", "rar", "7z", "tar", "gz", "tgz", "xz", "bz2", "iso", "xip", "app"].contains(e) { return .archives }
        if ["swift", "js", "ts", "tsx", "jsx", "py", "rb", "go", "rs", "c", "h", "cpp", "m", "java", "kt", "sh", "json", "yml", "yaml", "toml", "css", "html", "sql", "xml", "log", "ipynb", "patch", "diff"].contains(e) { return .code }
        if ["md", "txt", "csv", "tsv", "rtf", "pages", "numbers", "key", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "odt", "ods", "epub", "pdf"].contains(e) { return .documents }
        guard let t = UTType(filenameExtension: e) else { return .other }
        if t.conforms(to: .image) { return .images }; if t.conforms(to: .movie) || t.conforms(to: .video) { return .video }; if t.conforms(to: .audio) { return .audio }
        if t.conforms(to: .archive) || t.conforms(to: .diskImage) { return .archives }; if t.conforms(to: .sourceCode) { return .code }; if t.conforms(to: .text) || t.conforms(to: .content) { return .documents }
        return .other
    }
}

struct Item: Identifiable, Equatable { let url: URL; let kind: Kind; let size: Int64; let added: Date; var id: String { url.path } }
struct Move: Codable, Equatable { let from: String, to: String; let kind: Kind }
struct Run: Codable, Equatable { let date: Date; var moves: [Move]; var folders: [String] }

/// Everything that touches files. Two rules: nothing is ever deleted, and nothing is ever overwritten.
struct Tidier {
    static let boxName = "Diorama"
    let desk: URL, journal: URL
    var box: URL { desk.appendingPathComponent(Self.boxName, isDirectory: true) }
    private var fm: FileManager { .default }

    /// Loose files on the desktop. Folders, aliases, hidden files and unfinished downloads stay where they are.
    func scan() throws -> (items: [Item], folders: Int) {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey, .isSymbolicLinkKey, .isAliasFileKey, .isRegularFileKey, .fileSizeKey, .addedToDirectoryDateKey, .creationDateKey]
        var out: [Item] = [], folders = 0
        for u in try fm.contentsOfDirectory(at: desk, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) {
            guard let v = try? u.resourceValues(forKeys: Set(keys)) else { continue }
            if v.isSymbolicLink == true || v.isAliasFile == true { continue }
            let pack = v.isPackage == true; if v.isDirectory == true && !pack { if u.lastPathComponent != Self.boxName { folders += 1 }; continue }
            if ["download", "crdownload", "part", "partial", "icloud"].contains(u.pathExtension.lowercased()) || u.lastPathComponent.hasPrefix("~$") { continue }
            out.append(Item(url: URL(fileURLWithPath: u.path, isDirectory: v.isDirectory == true), kind: .of(u, package: pack), size: Int64(v.fileSize ?? 0), added: v.addedToDirectoryDate ?? v.creationDate ?? .distantPast))
        }
        return (out.sorted { ($0.kind.rawValue, $0.url.lastPathComponent) < ($1.kind.rawValue, $1.url.lastPathComponent) }, folders)
    }

    /// A free name next to `u`: "foto.png", "foto 2.png", "foto 3.png"…
    func free(_ u: URL, taken: Set<String> = []) -> URL {
        func busy(_ x: URL) -> Bool { var s = stat(); return lstat(x.path, &s) == 0 || taken.contains(x.path.lowercased()) }
        if !busy(u) { return u }
        let e = u.pathExtension, base = u.deletingPathExtension().lastPathComponent, dir = u.deletingLastPathComponent(); var n = 2
        while true { let c = dir.appendingPathComponent("\(base) \(n)" + (e.isEmpty ? "" : ".\(e)")); if !busy(c) { return c }; n += 1 }
    }

    func runs() -> [Run] { (try? JSONDecoder().decode([Run].self, from: Data(contentsOf: journal))) ?? [] }
    private func write(_ r: [Run]) throws { try fm.createDirectory(at: journal.deletingLastPathComponent(), withIntermediateDirectories: true); try JSONEncoder().encode(Array(r.suffix(50))).write(to: journal, options: .atomic) }

    /// Moves the files into their boxes. The way back is written down before the first one moves.
    func tidy(_ items: [Item]) throws -> (run: Run, failed: Int) {
        var taken = Set<String>(), run = Run(date: Date(), moves: [], folders: [])
        for i in items { let to = free(box.appendingPathComponent(i.kind.label, isDirectory: true).appendingPathComponent(i.url.lastPathComponent), taken: taken); taken.insert(to.path.lowercased()); run.moves.append(Move(from: i.url.path, to: to.path, kind: i.kind)) }
        for d in [box.path] + Set(items.map { box.appendingPathComponent($0.kind.label).path }).sorted() where !fm.fileExists(atPath: d) { run.folders.append(d) }
        let before = runs(); try write(before + [run])
        for d in run.folders { try fm.createDirectory(atPath: d, withIntermediateDirectories: true) }
        var done: [Move] = []; for m in run.moves { if (try? fm.moveItem(atPath: m.from, toPath: m.to)) != nil { done.append(m) } }
        let failed = run.moves.count - done.count; run.moves = done; try write(done.isEmpty ? before : before + [run]); return (run, failed)
    }

    /// Puts the last tidy-up back. A file whose place has been taken meanwhile gets a free name beside it.
    func undo() throws -> (back: Int, missing: Int) {
        var all = runs(); guard let r = all.popLast() else { return (0, 0) }
        var back = 0, stuck: [Move] = [], missing = 0
        for m in r.moves {
            guard fm.fileExists(atPath: m.to) else { missing += 1; continue }
            if (try? fm.moveItem(atPath: m.to, toPath: free(URL(fileURLWithPath: m.from)).path)) != nil { back += 1 } else { stuck.append(m) }
        }
        for d in r.folders.reversed() { let ds = d + "/.DS_Store"; if (try? fm.contentsOfDirectory(atPath: d)) == [".DS_Store"] { unlink(ds) }; rmdir(d) }      // rmdir only ever removes empty folders
        if !stuck.isEmpty { all.append(Run(date: r.date, moves: stuck, folders: r.folders)) }
        try write(all); return (back, missing)
    }
}
