// Renders the AutoSleep app icon and builds Resources/AppIcon.icns.
// Usage: swift scripts/make-icon.swift
import AppKit

let size: CGFloat = 1024

func render() -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size), pixelsHigh: Int(size),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext

    // macOS icon grid: 824pt rounded square centered in 1024.
    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)

    // Drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28,
                  color: NSColor.black.withAlphaComponent(0.35).cgColor)
    ctx.addPath(tilePath)
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.fillPath()
    ctx.restoreGState()

    // Night-sky gradient
    ctx.saveGState()
    ctx.addPath(tilePath)
    ctx.clip()
    let sky = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
        NSColor(red: 0.42, green: 0.36, blue: 0.95, alpha: 1).cgColor,
        NSColor(red: 0.20, green: 0.14, blue: 0.55, alpha: 1).cgColor,
        NSColor(red: 0.07, green: 0.05, blue: 0.22, alpha: 1).cgColor,
    ] as CFArray, locations: [0, 0.5, 1])!
    ctx.drawLinearGradient(sky, start: CGPoint(x: 300, y: 924), end: CGPoint(x: 724, y: 100), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

    // Soft glow behind the moon
    let glow = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
        NSColor(red: 1, green: 0.85, blue: 0.55, alpha: 0.45).cgColor,
        NSColor(red: 1, green: 0.85, blue: 0.55, alpha: 0).cgColor,
    ] as CFArray, locations: [0, 1])!
    let moonCenter = CGPoint(x: 470, y: 470)
    ctx.drawRadialGradient(glow, startCenter: moonCenter, startRadius: 0,
                           endCenter: moonCenter, endRadius: 420, options: [])

    // Stars (4-point sparkles)
    func sparkle(_ c: CGPoint, _ r: CGFloat, _ alpha: CGFloat) {
        let p = CGMutablePath()
        let w = r * 0.22
        p.move(to: CGPoint(x: c.x, y: c.y + r))
        p.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y), control: CGPoint(x: c.x + w, y: c.y + w))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - r), control: CGPoint(x: c.x + w, y: c.y - w))
        p.addQuadCurve(to: CGPoint(x: c.x - r, y: c.y), control: CGPoint(x: c.x - w, y: c.y - w))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + r), control: CGPoint(x: c.x - w, y: c.y + w))
        ctx.addPath(p)
        ctx.setFillColor(NSColor.white.withAlphaComponent(alpha).cgColor)
        ctx.fillPath()
    }
    sparkle(CGPoint(x: 760, y: 330), 34, 0.9)
    sparkle(CGPoint(x: 230, y: 780), 22, 0.7)
    sparkle(CGPoint(x: 820, y: 520), 16, 0.6)
    sparkle(CGPoint(x: 300, y: 230), 14, 0.5)

    // Crescent moon: a disc with an offset disc punched out.
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)
    let moonRadius: CGFloat = 250
    let moonRect = CGRect(x: moonCenter.x - moonRadius, y: moonCenter.y - moonRadius,
                          width: moonRadius * 2, height: moonRadius * 2)
    ctx.saveGState()
    ctx.addEllipse(in: moonRect)
    ctx.clip()
    let moonFill = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: [
        NSColor(red: 1.0, green: 0.97, blue: 0.82, alpha: 1).cgColor,
        NSColor(red: 1.0, green: 0.80, blue: 0.42, alpha: 1).cgColor,
    ] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(moonFill, start: CGPoint(x: moonRect.minX, y: moonRect.maxY),
                           end: CGPoint(x: moonRect.maxX, y: moonRect.minY), options: [])
    ctx.restoreGState()
    ctx.setBlendMode(.destinationOut)
    ctx.addEllipse(in: moonRect.offsetBy(dx: 150, dy: 110).insetBy(dx: 15, dy: 15))
    ctx.setFillColor(NSColor.black.cgColor)
    ctx.fillPath()
    ctx.endTransparencyLayer()

    // "z z" floating up to the right
    func z(_ text: String, at p: CGPoint, size s: CGFloat, alpha: CGFloat) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: s, weight: .heavy).rounded(),
            .foregroundColor: NSColor.white.withAlphaComponent(alpha),
        ]
        NSAttributedString(string: text, attributes: attrs).draw(at: p)
    }
    z("z", at: CGPoint(x: 600, y: 600), size: 120, alpha: 0.95)
    z("z", at: CGPoint(x: 700, y: 700), size: 86, alpha: 0.75)

    ctx.restoreGState()
    NSGraphicsContext.restoreGraphicsState()
    return rep
}

extension NSFont {
    func rounded() -> NSFont {
        guard let d = fontDescriptor.withDesign(.rounded) else { return self }
        return NSFont(descriptor: d, size: pointSize) ?? self
    }
}

func scaled(_ rep: NSBitmapImageRep, to px: Int) -> Data {
    let out = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: out)
    NSGraphicsContext.current?.imageInterpolation = .high
    rep.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
    NSGraphicsContext.restoreGraphicsState()
    return out.representation(using: .png, properties: [:])!
}

let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
let iconset = root.appendingPathComponent("build/AppIcon.iconset")
try? FileManager.default.removeItem(at: iconset)
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

let master = render()
for base in [16, 32, 128, 256, 512] {
    try scaled(master, to: base).write(to: iconset.appendingPathComponent("icon_\(base)x\(base).png"))
    try scaled(master, to: base * 2).write(to: iconset.appendingPathComponent("icon_\(base)x\(base)@2x.png"))
}
try scaled(master, to: 1024).write(to: root.appendingPathComponent("build/AppIcon-preview.png"))

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", iconset.path, "-o", root.appendingPathComponent("Resources/AppIcon.icns").path]
try iconutil.run()
iconutil.waitUntilExit()
print(iconutil.terminationStatus == 0 ? "Wrote Resources/AppIcon.icns" : "iconutil failed")
