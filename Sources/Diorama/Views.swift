import SwiftUI

extension Kind {
    var color: Color { [Color(red: 0.22, green: 0.50, blue: 1), Color(red: 1, green: 0.70, blue: 0.12), Color(red: 1, green: 0.27, blue: 0.24), Color(red: 1, green: 0.42, blue: 0.75), Color(red: 0.22, green: 0.78, blue: 0.45), Color(red: 0.10, green: 0.72, blue: 0.86), Color(red: 0.62, green: 0.44, blue: 1), Color(red: 0.55, green: 0.60, blue: 0.70)][rawValue] }
}
func bytes(_ n: Int64) -> String { let f = ByteCountFormatter(); f.countStyle = .file; return f.string(fromByteCount: n) }

/// Names controls so the self-test can press them with the mouse.
@MainActor enum Spots { static var at: [String: CGRect] = [:] }
extension View { func spot(_ n: String) -> some View { onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { Spots.at[n] = $0 } } }

struct MainView: View {
    @ObservedObject var m: Model; var prefix = ""
    var body: some View {
        VStack(spacing: 0) {
            Scene(m: m).frame(height: 230).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            if !m.boxes.isEmpty { Boxes(m: m, prefix: prefix).frame(height: 92).padding(.top, 10) }
            VStack(spacing: 5) {
                Text(title).font(.system(size: 24, weight: .semibold)).contentTransition(.numericText())
                Text(subtitle).font(.system(size: 13)).foregroundStyle(.white.opacity(0.68)).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true)
            }.padding(.top, 14)
            if m.denied || m.busy || !m.items.isEmpty || m.last != nil { action.padding(.top, 16) }
            if let s = m.message { Text(s).font(.system(size: 12)).foregroundStyle(Kind.images.color).multilineTextAlignment(.center).padding(.top, 10) }
            Divider().padding(.top, 18).padding(.bottom, 12)
            HStack { VStack(alignment: .leading, spacing: 2) { Text("Mantén-lo net").font(.system(size: 13, weight: .medium)); Text("Endreça sol el que faci més d'un dia que hi és").font(.system(size: 11.5)).foregroundStyle(.white.opacity(0.6)) }
                Spacer(); Toggle("Mantén-lo net", isOn: $m.auto).labelsHidden().toggleStyle(.switch).tint(Kind.documents.color).spot(prefix + "auto") }
        }.padding(18).frame(width: 440).fixedSize(horizontal: false, vertical: true).preferredColorScheme(.dark)
    }
    private var n: Int { m.going.count }
    private var title: String {
        if m.denied { return L("No puc veure l'Escriptori") }
        if m.busy { return m.flight?.into == false ? L("Tornant-ho a lloc…") : L("Endreçant…") }
        if m.items.isEmpty { return L("Escriptori net") }
        return n == 0 ? L("Tot es queda on és") : n == 1 ? L("1 fitxer per endreçar") : L("\(n) fitxers per endreçar")
    }
    private var subtitle: String {
        if m.denied { return L("Dona permís a Diorama a Configuració › Privadesa i seguretat › Fitxers i carpetes.") }
        if m.busy { return " " }
        if m.showsLast, let l = m.last { return l.moves.count == 1 ? L("1 fitxer desat a la carpeta Diorama. No s'ha esborrat res.") : L("\(l.moves.count) fitxers desats a la carpeta Diorama. No s'ha esborrat res.") }
        if m.items.isEmpty { return L("No hi ha cap fitxer solt.") }
        if n == 0 { return L("Clica una caixa de color per tornar-la a incloure.") }
        let all = bytes(m.going.reduce(0) { $0 + $1.size })
        return m.folders == 0 ? L("\(all) aniran a la carpeta Diorama de l'Escriptori.") : m.folders == 1 ? L("\(all) aniran a la carpeta Diorama de l'Escriptori. La teva carpeta no es toca.") : L("\(all) aniran a la carpeta Diorama de l'Escriptori. Les teves \(m.folders) carpetes no es toquen.")
    }
    @ViewBuilder private var action: some View {
        if m.denied { Big(L("Obre Configuració"), "lock.open.fill", Kind.images.color) { Model.openPrivacy() } }
        else if m.showsLast && !m.busy {
            HStack(spacing: 10) { Big(L("Obre la carpeta"), "folder.fill", Kind.captures.color) { m.openBox() }.spot(prefix + "open"); Big(L("Desfés"), "arrow.uturn.backward", .white.opacity(0.16)) { m.undo() }.spot(prefix + "undo") }
        } else {
            HStack(spacing: 10) {
                Big(L("Endreça"), "sparkles", Kind.documents.color) { m.tidy() }.disabled(m.busy || n == 0).opacity(m.busy || n == 0 ? 0.4 : 1).spot(prefix + "tidy")
                if m.last != nil && !m.busy { Big(L("Desfés l'última"), "arrow.uturn.backward", .white.opacity(0.16)) { m.undo() }.spot(prefix + "undo") }
            }
        }
    }
}

struct Big: View {
    let t, i: String, c: Color, a: () -> Void; @State private var h = false
    init(_ t: String, _ i: String, _ c: Color, _ a: @escaping () -> Void) { self.t = t; self.i = i; self.c = c; self.a = a }
    var body: some View {
        Button(action: a) { HStack(spacing: 8) { Image(systemName: i).font(.system(size: 14, weight: .semibold)); Text(t).font(.system(size: 15, weight: .semibold)).lineLimit(1) }
            .foregroundStyle(.white).shadow(color: .black.opacity(0.35), radius: 1, y: 0.5).frame(maxWidth: .infinity).frame(height: 44).background(c.opacity(h ? 1 : 0.88), in: RoundedRectangle(cornerRadius: 12, style: .continuous)).contentShape(Rectangle()) }
            .buttonStyle(.plain).onHover { h = $0 }
    }
}

/// One box of colour per kind of file. Pressing it leaves that kind on the desktop.
struct Boxes: View {
    @ObservedObject var m: Model; let prefix: String
    var body: some View {
        let b = m.boxes
        HStack(spacing: 0) {
            ForEach(b, id: \.kind) { k, n in
                let off = !m.showsLast && m.spared.contains(k)
                Button { if !m.showsLast { m.toggle(k) } } label: {
                    VStack(spacing: 5) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: k.icon).font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).frame(width: 44, height: 44).background(off ? AnyShapeStyle(.white.opacity(0.10)) : AnyShapeStyle(k.color.gradient), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            Text("\(n)").font(.system(size: 11, weight: .bold).monospacedDigit()).foregroundStyle(.black.opacity(0.85)).padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18).background(.white, in: Capsule()).offset(x: 8, y: -6)
                        }
                        Text(k.label).font(.system(size: 10.5, weight: .medium)).lineLimit(1).minimumScaleFactor(0.7).frame(height: 14)
                        Text(off ? L("es queda") : " ").font(.system(size: 10)).lineLimit(1).foregroundStyle(.white.opacity(0.6))
                    }.opacity(off ? 0.55 : 1).frame(maxWidth: .infinity).contentShape(Rectangle())
                }.buttonStyle(.plain).allowsHitTesting(!m.busy).help(tip(k, off)).spot(prefix + "box\(k.rawValue)")
            }
        }
    }
    private func tip(_ k: Kind, _ off: Bool) -> String {
        if m.showsLast { return L("\(k.label): desats a la carpeta Diorama") }
        let f = m.items.filter { $0.kind == k }.map(\.url.lastPathComponent)
        return f.prefix(10).joined(separator: "\n") + (f.count > 10 ? "\n" + L("i \(f.count - 10) més") : "") + "\n\n" + (off ? L("Clica per endreçar-los") : L("Clica per deixar-los a l'Escriptori"))
    }
}

/// The diorama: a small desktop with one sheet of colour for each loose file.
struct Scene: View {
    @ObservedObject var m: Model
    var body: some View {
        TimelineView(.animation(paused: m.flight == nil)) { tl in Canvas { g, s in draw(&g, s, tl.date) } }
            .accessibilityElement().accessibilityLabel(m.items.isEmpty ? L("Escriptori net") : L("\(m.items.count) fitxers escampats"))
    }
    private func rnd(_ i: Int, _ k: Int) -> CGFloat { var x = UInt64(bitPattern: Int64(i * 7919 + k * 104_729 + 17)); x ^= x >> 12; x &*= 0x2545F4914F6CDD1D; x ^= x >> 27; x &*= 0x9E3779B97F4A7C15; return CGFloat(x >> 40) / CGFloat(1 << 24) }
    private func draw(_ g: inout GraphicsContext, _ s: CGSize, _ now: Date) {
        let all = CGRect(origin: .zero, size: s)
        g.fill(Path(all), with: .linearGradient(Gradient(colors: [Color(red: 0.15, green: 0.20, blue: 0.42), Color(red: 0.42, green: 0.26, blue: 0.50), Color(red: 0.80, green: 0.45, blue: 0.42)]), startPoint: .zero, endPoint: CGPoint(x: s.width * 0.6, y: s.height)))
        // Hills, so the empty desktop is still a place
        for (k, c) in [Color(red: 0.30, green: 0.18, blue: 0.40), Color(red: 0.18, green: 0.12, blue: 0.30)].enumerated() {
            var p = Path(); let base = s.height * (0.70 + 0.14 * CGFloat(k)); p.move(to: CGPoint(x: 0, y: s.height))
            for x in stride(from: 0, through: s.width + 6, by: 6) { p.addLine(to: CGPoint(x: x, y: base - sin(x / s.width * (4.2 + CGFloat(k) * 1.7) + CGFloat(k) * 2.1) * 20 - sin(x / 41 + CGFloat(k)) * 4)) }
            p.addLine(to: CGPoint(x: s.width + 6, y: s.height)); p.closeSubpath(); g.fill(p, with: .color(c.opacity(0.85)))
        }
        g.fill(Path(CGRect(x: 0, y: 0, width: s.width, height: 11)), with: .color(.black.opacity(0.28)))
        let b = m.boxes.map(\.kind), kinds = m.busy ? Array(Set(m.sheets.map(\.kind))).sorted { $0.rawValue < $1.rawValue } : b, line = b.isEmpty ? kinds : b
        let n = m.sheets.count, k = n > 90 ? 0.62 : n > 45 ? 0.78 : 1.0, w = 25.0 * k, h = 31.0 * k
        for sh in m.sheets {
            let into = m.flight?.into ?? !m.showsLast; var q: CGFloat = m.showsLast ? 1 : 0
            if let f = m.flight { let d = Double(rnd(sh.seed, 5)) * 0.4, x = min(1, max(0, (now.timeIntervalSince(f.start) - d) / (Model.flightTime - 0.45))), e = x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2; q = into ? e : 1 - e }
            if q >= 0.999 { continue }
            let from = CGPoint(x: 26 + rnd(sh.seed, 1) * (s.width - 52), y: 34 + rnd(sh.seed, 2) * (s.height - 66)), col = CGFloat((line.firstIndex(of: sh.kind) ?? 0)) + 0.5, to = CGPoint(x: col / CGFloat(max(1, line.count)) * s.width, y: s.height + 30)
            let lift = sin(q * .pi) * 34, pt = CGPoint(x: from.x + (to.x - from.x) * q, y: from.y + (to.y - from.y) * q - lift)
            let spared = !m.busy && m.spared.contains(sh.kind)
            g.drawLayer { l in
                l.translateBy(x: pt.x, y: pt.y); l.rotate(by: .degrees(Double(rnd(sh.seed, 3) - 0.5) * 34 * Double(1 - q))); l.opacity = spared ? 0.35 : 1
                let r = CGRect(x: -w / 2, y: -h / 2, width: w, height: h), page = Path(roundedRect: r, cornerRadius: 4 * k)
                l.addFilter(.shadow(color: .black.opacity(0.35), radius: 3, y: 2)); l.fill(page, with: .color(.white))
                l.fill(Path(roundedRect: CGRect(x: r.minX + 3 * k, y: r.minY + 3 * k, width: w - 6 * k, height: h * 0.52), cornerRadius: 2 * k), with: .color(sh.kind.color))
                for i in 0..<2 { l.fill(Path(CGRect(x: r.minX + 4 * k, y: r.minY + h * (0.70 + 0.13 * CGFloat(i)), width: (w - 8 * k) * (i == 0 ? 1 : 0.6), height: 1.8 * k)), with: .color(.black.opacity(0.22))) }
            }
        }
    }
}
