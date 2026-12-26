// Builds captioned App Store screenshots (6.9-inch, 1320 x 2868) from raw Simulator captures.
// Run: swift appstore/make_screenshots.swift   (from the project folder)
import AppKit

let root = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "appstore/screenshots")
let size = CGSize(width: 1320, height: 2868)

struct Shot { let file: String; let title: String; let subtitle: String; let red: Bool }
let shots = [
    Shot(file: "1-ugly", title: "Spot junk food\nin one scan", subtitle: "Every product scored Good, Bad or Ugly", red: true),
    Shot(file: "2-good", title: "Find food that's\nactually good", subtitle: "Real ingredients, low sugar, no worrying additives", red: false),
    Shot(file: "3-concerns", title: "Every reason in\nplain English", subtitle: "Hidden sugars, dyes, seed oils and risky additives", red: true),
    Shot(file: "4-bars", title: "Sugar, fat and salt\nat a glance", subtitle: "Traffic-light bars based on UK and EU standards", red: false),
    Shot(file: "5-history", title: "Keep track of\nwhat you buy", subtitle: "No account. Your scans stay on your iPhone", red: true),
]

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

let out = root.appendingPathComponent("final")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

for shot in shots {
    guard let raw = NSImage(contentsOf: root.appendingPathComponent("raw/\(shot.file).png")) else { fatalError("missing \(shot.file)") }
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    // Background
    let bgTop = shot.red ? color(0xF0384A) : color(0xFFF3F4)
    let bgBottom = shot.red ? color(0xD81F30) : color(0xFDE1E4)
    NSGradient(starting: bgTop, ending: bgBottom)!.draw(in: CGRect(origin: .zero, size: size), angle: -90)
    let ink = shot.red ? NSColor.white : color(0x2B1114)
    let soft = shot.red ? NSColor.white.withAlphaComponent(0.88) : color(0x6E4F53)

    // Headline + subline (AppKit's origin is bottom-left)
    let para = NSMutableParagraphStyle(); para.alignment = .center; para.lineSpacing = 4
    let title = NSAttributedString(string: shot.title, attributes: [
        .font: NSFont.systemFont(ofSize: 104, weight: .heavy), .foregroundColor: ink, .paragraphStyle: para, .kern: -1.5])
    title.draw(in: CGRect(x: 80, y: size.height - 150 - 270, width: size.width - 160, height: 270))
    let sub = NSAttributedString(string: shot.subtitle, attributes: [
        .font: NSFont.systemFont(ofSize: 46, weight: .medium), .foregroundColor: soft, .paragraphStyle: para])
    sub.draw(in: CGRect(x: 90, y: size.height - 150 - 270 - 90, width: size.width - 180, height: 70))

    // Phone: bezel + screenshot, bottom of the phone runs off the canvas slightly
    let scale: CGFloat = 0.80
    let screen = CGSize(width: 1320 * scale, height: 2868 * scale)
    let bezel: CGFloat = 26
    let phoneRect = CGRect(x: (size.width - screen.width) / 2 - bezel, y: -120, width: screen.width + bezel * 2, height: screen.height + bezel * 2)
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.30); shadow.shadowBlurRadius = 60; shadow.shadowOffset = CGSize(width: 0, height: -20)
    NSGraphicsContext.saveGraphicsState(); shadow.set()
    color(0x1A0A0C).setFill(); NSBezierPath(roundedRect: phoneRect, xRadius: 150, yRadius: 150).fill()
    NSGraphicsContext.restoreGraphicsState()
    let screenRect = phoneRect.insetBy(dx: bezel, dy: bezel)
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: screenRect, xRadius: 126, yRadius: 126).addClip()
    raw.draw(in: screenRect)
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
    // App Store screenshots must not have transparency: flatten via JPEG.
    let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.95])!
    try! jpeg.write(to: out.appendingPathComponent("\(shot.file).jpg"))
    print("wrote \(shot.file).jpg")
}
