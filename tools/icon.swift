import AppKit
// Draws the app icon: a tray with three sheets of colour. Usage: swift icon.swift out.iconset
let out = CommandLine.arguments[1]; try! FileManager.default.createDirectory(atPath: out, withIntermediateDirectories: true)
func draw(_ px: Int) -> Data {
    let r = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: r); let c = NSGraphicsContext.current!.cgContext; c.scaleBy(x: CGFloat(px) / 1024, y: CGFloat(px) / 1024)
    func rgb(_ a: CGFloat, _ b: CGFloat, _ d: CGFloat) -> NSColor { NSColor(srgbRed: a, green: b, blue: d, alpha: 1) }
    let body = NSBezierPath(roundedRect: NSRect(x: 100, y: 100, width: 824, height: 824), xRadius: 186, yRadius: 186); body.addClip()
    NSGradient(colors: [rgb(0.80, 0.45, 0.42), rgb(0.42, 0.26, 0.50), rgb(0.15, 0.20, 0.42)])!.draw(in: body, angle: 90)
    func shadow(_ b: CGFloat) { let s = NSShadow(); s.shadowColor = .black.withAlphaComponent(0.35); s.shadowBlurRadius = b * CGFloat(px) / 1024; s.shadowOffset = NSSize(width: 0, height: -b * 0.4 * CGFloat(px) / 1024); s.set() }
    for (x, y, a, col) in [(340, 560, 14, rgb(1, 0.70, 0.12)), (684, 560, -14, rgb(0.22, 0.50, 1)), (512, 600, 0, rgb(0.22, 0.78, 0.45))] as [(CGFloat, CGFloat, CGFloat, NSColor)] {
        NSGraphicsContext.saveGraphicsState(); c.translateBy(x: x, y: y); c.rotate(by: a * .pi / 180); shadow(34)
        NSColor.white.setFill(); NSBezierPath(roundedRect: NSRect(x: -135, y: -185, width: 270, height: 370), xRadius: 34, yRadius: 34).fill(); NSShadow().set()
        col.setFill(); NSBezierPath(roundedRect: NSRect(x: -107, y: -30, width: 214, height: 187), xRadius: 20, yRadius: 20).fill(); NSGraphicsContext.restoreGraphicsState()
    }
    shadow(44); NSGradient(colors: [rgb(0.13, 0.10, 0.24), rgb(0.24, 0.18, 0.38)])!.draw(in: { let p = NSBezierPath(roundedRect: NSRect(x: 196, y: 214, width: 632, height: 270), xRadius: 58, yRadius: 58); NSColor.black.setFill(); p.fill(); return p }(), angle: 90)
    NSShadow().set(); NSColor.white.withAlphaComponent(0.85).setFill(); NSBezierPath(roundedRect: NSRect(x: 432, y: 326, width: 160, height: 34), xRadius: 17, yRadius: 17).fill()
    return r.representation(using: .png, properties: [:])!
}
for s in [16, 32, 128, 256, 512] { try! draw(s).write(to: URL(fileURLWithPath: "\(out)/icon_\(s)x\(s).png")); try! draw(s * 2).write(to: URL(fileURLWithPath: "\(out)/icon_\(s)x\(s)@2x.png")) }
