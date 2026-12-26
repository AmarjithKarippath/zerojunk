// Builds App Store header artwork at the two sizes App Store Connect accepts:
// 5244 x 2950 and 3840 x 1646. RGB, sRGB, no transparency. Key content stays in the
// centre so it survives cropping on different devices. No text: the App Store adds
// the app's name and icon on top of the header itself.
// Run from the project folder: swift appstore/make_header.swift
import AppKit

let root = URL(fileURLWithPath: "appstore")
let shots = root.appendingPathComponent("screenshots/raw")
let out = root.appendingPathComponent("header")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func color(_ hex: UInt32, _ a: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: a)
}
func load(_ name: String) -> NSImage {
    guard let img = NSImage(contentsOf: shots.appendingPathComponent("\(name).png")) else { fatalError("missing \(name)") }
    return img
}

/// Draws a phone (bezel + screenshot) centred at `center`, `height` tall, rotated by `angle` degrees.
func drawPhone(_ img: NSImage, center: CGPoint, height: CGFloat, angle: CGFloat) {
    let screenH = height, screenW = height * 1320 / 2868
    let bezel = height * 0.012
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.saveGState()
    ctx.translateBy(x: center.x, y: center.y)
    ctx.rotate(by: angle * .pi / 180)
    let phone = CGRect(x: -screenW / 2 - bezel, y: -screenH / 2 - bezel, width: screenW + bezel * 2, height: screenH + bezel * 2)
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowBlurRadius = height * 0.04
    shadow.shadowOffset = CGSize(width: 0, height: -height * 0.015)
    NSGraphicsContext.saveGraphicsState(); shadow.set()
    color(0x1A0A0C).setFill()
    NSBezierPath(roundedRect: phone, xRadius: height * 0.068, yRadius: height * 0.068).fill()
    NSGraphicsContext.restoreGraphicsState()
    let screen = phone.insetBy(dx: bezel, dy: bezel)
    NSGraphicsContext.saveGraphicsState()
    NSBezierPath(roundedRect: screen, xRadius: height * 0.058, yRadius: height * 0.058).addClip()
    img.draw(in: screen)
    NSGraphicsContext.restoreGraphicsState()
    ctx.restoreGState()
}

func render(width: Int, height: Int, phoneHeight: CGFloat, spread: CGFloat, name: String) {
    let size = CGSize(width: width, height: height)
    // Opaque sRGB canvas: "noneSkipLast" means the image has no alpha channel at all.
    let cg = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    cg.interpolationQuality = .high
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: cg, flipped: false)

    // Brand background: red gradient with soft rings echoing the score ring in the icon.
    NSGradient(colors: [color(0xF24A5B), color(0xED2939), color(0xC81E2E)])!
        .draw(in: CGRect(origin: .zero, size: size), angle: -60)
    let ringW = CGFloat(height) * 0.05
    for (cx, cy, r, a) in [(0.12, 0.85, 0.42, 0.10), (0.9, 0.12, 0.5, 0.08), (0.5, 0.5, 0.62, 0.05)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
        let rr = CGFloat(height) * r
        let ring = NSBezierPath(ovalIn: CGRect(x: CGFloat(width) * cx - rr, y: CGFloat(height) * cy - rr, width: rr * 2, height: rr * 2))
        ring.lineWidth = ringW
        NSColor.white.withAlphaComponent(a).setStroke(); ring.stroke()
    }

    // Three phones: Good (left), Ugly (front, centre), nutrition bars (right).
    let mid = CGPoint(x: CGFloat(width) / 2, y: CGFloat(height) / 2)
    drawPhone(load("2-good"), center: CGPoint(x: mid.x - spread, y: mid.y - phoneHeight * 0.03), height: phoneHeight * 0.9, angle: 8)
    drawPhone(load("4-bars"), center: CGPoint(x: mid.x + spread, y: mid.y - phoneHeight * 0.03), height: phoneHeight * 0.9, angle: -8)
    drawPhone(load("1-ugly"), center: mid, height: phoneHeight, angle: 0)

    NSGraphicsContext.restoreGraphicsState()
    let rep = NSBitmapImageRep(cgImage: cg.makeImage()!)
    let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.9])!
    try! jpeg.write(to: out.appendingPathComponent("\(name).jpg"))
    let png = rep.representation(using: .png, properties: [:])!
    try! png.write(to: out.appendingPathComponent("\(name).png"))
    print("wrote \(name) \(width)x\(height)")
}

render(width: 5244, height: 2950, phoneHeight: 2360, spread: 1050, name: "header-5244x2950")
render(width: 3840, height: 1646, phoneHeight: 1330, spread: 640, name: "header-3840x1646")
