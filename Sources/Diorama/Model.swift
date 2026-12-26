import AppKit
import SwiftUI

@MainActor final class Model: ObservableObject {
    nonisolated static let testing = CommandLine.arguments.contains("--selftest")
    @Published private(set) var items: [Item] = []
    @Published private(set) var folders = 0
    @Published private(set) var last: Run?
    @Published private(set) var denied = false
    @Published private(set) var message: String?
    /// Kinds the person wants left on the desktop
    @Published var spared: Set<Kind> { didSet { store.set(spared.map(\.rawValue), forKey: "spared") } }
    @Published var auto: Bool { didSet { store.set(auto, forKey: "auto"); if auto { tidyOld() } } }
    // The little scene: sheets fly from the desktop to the boxes (1) or back (0)
    struct Sheet: Identifiable { let id: Int; let kind: Kind; let seed: Int }
    @Published private(set) var sheets: [Sheet] = []
    @Published private(set) var flight: (start: Date, into: Bool)?
    static let flightTime = 1.15
    @Published private(set) var busy = false

    let tidier: Tidier; private let store: UserDefaults
    private var watch: DispatchSourceFileSystemObject?, timer: Timer?, again: Task<Void, Never>?

    init(desk: URL, support: URL, store: UserDefaults) {
        self.store = store; tidier = Tidier(desk: desk, journal: support.appendingPathComponent("historial.json"))
        spared = Set((store.array(forKey: "spared") as? [Int] ?? []).compactMap(Kind.init)); auto = store.bool(forKey: "auto")
        last = tidier.runs().last; reload(); listen()
        timer = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tidyOld() } }; timer?.tolerance = 300
    }
    var going: [Item] { items.filter { !spared.contains($0.kind) } }
    var kinds: [Kind] { let here = Set(items.map(\.kind)); return Kind.allCases.filter { here.contains($0) } }
    /// Boxes to draw: what is waiting, or what was put away last
    var boxes: [(kind: Kind, count: Int)] {
        let src = showsLast ? (last?.moves.map(\.kind) ?? []) : items.map(\.kind)
        return Dictionary(grouping: src, by: { $0 }).map { ($0.key, $0.value.count) }.sorted { $0.0.rawValue < $1.0.rawValue }
    }
    var showsLast: Bool { items.isEmpty && last != nil }

    func reload() { Task { await refresh() } }
    /// Looks at the desktop away from the interface. If two looks overlap, only the newest counts.
    private func refresh(history: Bool = false) async {
        guard !busy else { return }; round += 1; let r = round, t = tidier
        let s = await Task.detached(priority: .userInitiated) { () -> ((items: [Item], folders: Int)?, Run?) in autoreleasepool { (try? t.scan(), history ? t.runs().last : nil) } }.value
        guard r == round, !busy else { return }
        denied = s.0 == nil; let i = s.0?.items ?? []; if items != i { items = i }; folders = s.0?.folders ?? 0; if history { last = s.1 }; if flight == nil { layOut() }
    }
    private var round = 0
    private func layOut() { let k = showsLast ? (last?.moves.map(\.kind) ?? []) : items.map(\.kind); sheets = k.prefix(140).enumerated().map { Sheet(id: $0.offset, kind: $0.element, seed: $0.offset) } }
    /// The desktop folder tells when something changes in it.
    private func listen() {
        watch?.cancel(); let fd = open(tidier.desk.path, O_EVTONLY); guard fd >= 0 else { return }
        let w = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: .write, queue: .main)
        w.setEventHandler { [weak self] in MainActor.assumeIsolated { self?.again?.cancel(); self?.again = Task { try? await Task.sleep(nanoseconds: 300_000_000); if !Task.isCancelled { self?.reload() } } } }
        w.setCancelHandler { close(fd) }; w.resume(); watch = w
    }

    func toggle(_ k: Kind) { if spared.contains(k) { spared.remove(k) } else { spared.insert(k) } }
    func tidy() { run(going) }
    /// Kept tidy on its own: only what has been lying there for more than a day.
    func tidyOld() { guard auto, !busy else { return }; Task { await refresh(); guard auto, !busy else { return }; let old = going.filter { $0.added < Date().addingTimeInterval(-86_400) }; if !old.isEmpty { run(old) } } }
    private func run(_ what: [Item]) {
        guard !busy, !what.isEmpty else { return }; busy = true; message = nil; let t = tidier
        sheets = what.prefix(140).enumerated().map { Sheet(id: $0.offset, kind: $0.element.kind, seed: $0.offset) }; flight = (Date(), true)
        Task { let r = await Task.detached(priority: .userInitiated) { Result { try t.tidy(what) } }.value
            try? await Task.sleep(nanoseconds: UInt64(Self.flightTime * 1e9)); flight = nil; busy = false
            switch r { case .success(let x): if x.failed > 0 { message = L("\(x.failed) no s'han pogut moure i es queden on eren.") }
                       case .failure(let e): message = L("No s'ha pogut endreçar: \(e.localizedDescription)") }
            await refresh(history: true); malloc_zone_pressure_relief(nil, 0) }
    }
    func undo() {
        guard !busy, let l = last else { return }; busy = true; message = nil; let t = tidier
        sheets = l.moves.prefix(140).enumerated().map { Sheet(id: $0.offset, kind: $0.element.kind, seed: $0.offset) }; flight = (Date(), false)
        Task { let r = await Task.detached(priority: .userInitiated) { Result { try t.undo() } }.value
            try? await Task.sleep(nanoseconds: UInt64(Self.flightTime * 1e9)); flight = nil; busy = false
            switch r { case .success(let x): if x.missing > 0 { message = L("\(x.missing) ja no eren a la carpeta Diorama.") }
                       case .failure(let e): message = L("No s'ha pogut desfer: \(e.localizedDescription)") }
            await refresh(history: true); malloc_zone_pressure_relief(nil, 0) }
    }
    func openBox() { NSWorkspace.shared.open(FileManager.default.fileExists(atPath: tidier.box.path) ? tidier.box : tidier.desk) }
    static func openPrivacy() { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_FilesAndFolders")!) }
}
