// Captioned App Store screenshots for iPhone Duo, at Apple's exact sizes:
//   outer display 1398 x 2034 (portrait), inner display 2853 x 2007 (landscape).
// Raw captures come from the iPhone Duo Simulator (see README). Output has no alpha channel.
// Run from the project folder: swift appstore/make_duo_screenshots.swift
import AppKit

let root = URL(fileURLWithPath: "appstore/screenshots/duo")

struct Shot { let file: String; let title: String; let subtitle: String; let red: Bool }
let shots = [
    Shot(file: "1-ugly", title: "Spot junk food in one scan", subtitle: "Every product scored Good, Bad or Ugly", red: true),
    Shot(file: "2-good", title: "Find food that's actually good", subtitle: "Real ingredients, low sugar, no worrying additives", red: false),
    Shot(file: "3-concerns", title: "Every reason in plain English", subtitle: "Hidden sugars, dyes, seed oils and risky additives", red: true),
    Shot(file: "4-bars", title: "Sugar, fat and salt at a glance", subtitle: "Traffic-light bars based on UK and EU standards", red: false),
    Shot(file: "5-history", title: "Keep track of what you buy", subtitle: "No account. Your scans stay on your iPhone", red: true),
]

func color(_ hex: UInt32) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

func render(_ shot: Shot, rawDir: String, outDir: String, width: Int, height: Int) {
    guard let raw = NSImage(contentsOf: root.appendingPathComponent("\(rawDir)/\(shot.file).png")) else { fatalError("missing \(rawDir)/\(shot.file)") }
    let W = CGFloat(width), H = CGFloat(height)
    let portrait = H > W
    let cg = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    cg.interpolationQuality = .high
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: false)

    let top = shot.red ? color(0xF0384A) : color(0xFFF3F4)
    let bottom = shot.red ? color(0xD81F30) : color(0xFDE1E4)
    NSGradient(starting: top, ending: bottom)!.draw(in: CGRect(x: 0, y: 0, width: W, height: H), angle: -90)
    let ink = shot.red ? NSColor.white : color(0x2B1114)
    let soft = shot.red ? NSColor.white.withAlphaComponent(0.88) : color(0x6E4F53)

    // Headline + subline across the top (AppKit's origin is bottom-left).
    let titleSize = portrait ? W * 0.068 : H * 0.068
    let subSize = titleSize * 0.44
    let para = NSMutableParagraphStyle(); para.alignment = .center
    let titleTop = H * (portrait ? 0.055 : 0.05)
    NSAttributedString(string: shot.title, attributes: [.font: NSFont.systemFont(ofSize: titleSize, weight: .heavy),
        .foregroundColor: ink, .paragraphStyle: para, .kern: -1])
        .draw(in: CGRect(x: W * 0.05, y: H - titleTop - titleSize * 1.3, width: W * 0.9, height: titleSize * 1.3))
    let subTop = titleTop + titleSize * 1.35
    NSAttributedString(string: shot.subtitle, attributes: [.font: NSFont.systemFont(ofSize: subSize, weight: .medium),
        .foregroundColor: soft, .paragraphStyle: para])
        .draw(in: CGRect(x: W * 0.05, y: H - subTop - subSize * 1.4, width: W * 0.9, height: subSize * 1.4))

    // The real screen, as a rounded card with a dark rim, running off the bottom edge.
    let cardTop = subTop + subSize * 1.4 + H * 0.035
    let cardW = W * (portrait ? 0.84 : 0.80)
    let cardH = cardW * raw.size.height / raw.size.width
    let rim = W * 0.012
    let screen = CGRect(x: (W - cardW) / 2, y: H - cardTop - cardH, width: cardW, height: cardH)
    let frame = screen.insetBy(dx: -rim, dy: -rim)
    let radius = min(W, H) * 0.06
    let shadow = NSShadow(); shadow.shadowColor = NSColor.black.withAlphaComponent(0.28)
    shadow.shadowBlurRadius = W * 0.025; shadow.shadowOffset = CGSize(width: 0, height: -W * 0.008)
    NSGraphicsContext.saveGraphicsState(); shadow.set()
    color(0x1A0A0C).setFill(); NSBezierPath(roundedRect: frame, xRadius: radius + rim, yRadius: radius + rim).fill()
    NSGraphicsContext.restoreGraphicsState()
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: screen, xRadius: radius, yRadius: radius).addClip()
    raw.draw(in: screen)
    NSGraphicsContext.restoreGraphicsState()

    NSGraphicsContext.restoreGraphicsState()
    let out = root.appendingPathComponent(outDir)
    try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
    let jpeg = NSBitmapImageRep(cgImage: cg.makeImage()!).representation(using: .jpeg, properties: [.compressionFactor: 0.92])!
    try! jpeg.write(to: out.appendingPathComponent("\(shot.file).jpg"))
}

for shot in shots {
    render(shot, rawDir: "raw-outer", outDir: "outer-1398x2034", width: 1398, height: 2034)
    render(shot, rawDir: "raw-inner", outDir: "inner-2853x2007", width: 2853, height: 2007)
    print("wrote \(shot.file)")
}
