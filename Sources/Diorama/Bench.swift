import AppKit

/// `--selftest <folder> --bench`: how much processor and memory each situation takes. Windows stay beneath everything.
@MainActor enum Bench {
    struct Use { let cpu: Double, wall: Double, wakes: UInt64, mem: Double, peak: Double }
    private static let tick: Double = { var t = mach_timebase_info_data_t(); mach_timebase_info(&t); return Double(t.numer) / Double(t.denom) / 1e9 }()
    static func use() -> Use { var u = rusage_info_v4(); _ = withUnsafeMutablePointer(to: &u) { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0) } }; return Use(cpu: Double(u.ri_user_time + u.ri_system_time) * tick, wall: ProcessInfo.processInfo.systemUptime, wakes: u.ri_interrupt_wkups + u.ri_pkg_idle_wkups, mem: Double(u.ri_phys_footprint) / 1e6, peak: Double(u.ri_lifetime_max_phys_footprint) / 1e6) }
    static func wait(_ s: Double) async { try? await Task.sleep(nanoseconds: UInt64(s * 1e9)) }
    static func say(_ s: String) { print(s); fflush(stdout) }
    static func report(_ n: String, _ a: Use, _ extra: String = "") { let b = use(), t = b.wall - a.wall; say(String(format: "%@ | %.2f %% CPU | %.0f MB | %.1f desp/s | %.2f s %@", n.padding(toLength: 34, withPad: " ", startingAt: 0), (b.cpu - a.cpu) / t * 100, b.mem, Double(b.wakes - a.wakes) / t, t, extra)) }
    static func rest(_ n: String, _ s: Double, _ extra: () -> String = { "" }) async { await wait(1); let a = use(); await wait(s); report(n, a, extra()) }
    static func end() { say(String(format: "pic de memòria %.0f MB", use().peak)); exit(0) }
    static func run(_ d: AppDelegate, _ dir: String) async {
        let m = d.model!, w = d.window!, desk = dir + "/Escriptori"; await rest("finestra oberta, buit", 6)
        for i in 0..<2000 { FileManager.default.createFile(atPath: "\(desk)/fitxer \(i).\(["png", "pdf", "swift", "zip", "mp3", "mov", "txt", "xyz"][i % 8])", contents: Data("x".utf8)) }
        await wait(1.5); var t = ProcessInfo.processInfo.systemUptime; for _ in 0..<10 { autoreleasepool { _ = try? m.tidier.scan() } }; say(String(format: "mirar 2000 fitxers: %.1f ms", (ProcessInfo.processInfo.systemUptime - t) * 100)); say("vistos: \(m.items.count)")
        await rest("finestra oberta, 2000 fitxers", 6)
        var a = use(); t = ProcessInfo.processInfo.systemUptime; _ = try? m.tidier.tidy(m.items); say(String(format: "moure 2000 fitxers: %.0f ms", (ProcessInfo.processInfo.systemUptime - t) * 1000)); t = ProcessInfo.processInfo.systemUptime; _ = try? m.tidier.undo(); say(String(format: "tornar-los: %.0f ms", (ProcessInfo.processInfo.systemUptime - t) * 1000)); await wait(1)
        a = use(); m.tidy(); await wait(1.3); report("animació d'endreçar", a); while m.busy { await wait(0.1) }; m.undo(); await wait(2)
        let m0 = use().mem; for _ in 0..<8 { m.tidy(); await wait(0.1); while m.busy { await wait(0.05) }; m.undo(); await wait(0.1); while m.busy { await wait(0.05) } }; let m1 = use().mem; for _ in 0..<60 { d.togglePanel(); await wait(0.03); d.closePanel(); await wait(0.01) }; await wait(1); say(String(format: "memòria: %.0f MB → 8 cicles %.0f MB → 60 obertures de la barra %.0f MB", m0, m1, use().mem))
        w.performClose(nil); await rest("finestra tancada", 10); end()
    }
}
