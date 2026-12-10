// Generates the app icon set: violet→pink rounded square with a white check.
// Run: swift tools/make-icon.swift MeningKunlarim/Assets.xcassets/AppIcon.appiconset
import AppKit
import Foundation

let outDir = CommandLine.arguments[1]

func render(_ px: Int) -> Data {
    let s = CGFloat(px)
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    let ctx = NSGraphicsContext.current!.cgContext

    // macOS icon grid: 824/1024 body with a soft shadow.
    let inset = s * 100 / 1024
    let body = CGRect(x: inset, y: inset * 1.15, width: s - inset * 2, height: s - inset * 2)
    let radius = body.width * 0.225
    let path = CGPath(roundedRect: body, cornerWidth: radius, cornerHeight: radius, transform: nil)

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -s * 0.012), blur: s * 0.03,
                  color: NSColor(calibratedRed: 0.3, green: 0.16, blue: 0.5, alpha: 0.35).cgColor)
    ctx.addPath(path); ctx.setFillColor(NSColor.white.cgColor); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(path); ctx.clip()
    let colors = [NSColor(calibratedRed: 0.655, green: 0.545, blue: 0.98, alpha: 1).cgColor,   // #A78BFA
                  NSColor(calibratedRed: 0.486, green: 0.227, blue: 0.929, alpha: 1).cgColor,  // #7C3AED
                  NSColor(calibratedRed: 0.925, green: 0.282, blue: 0.6, alpha: 1).cgColor]    // #EC4899
    let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors as CFArray,
                          locations: [0, 0.6, 1])!
    ctx.drawLinearGradient(grad, start: CGPoint(x: body.minX, y: body.maxY),
                           end: CGPoint(x: body.maxX, y: body.minY), options: [])
    ctx.restoreGState()

    // white check
    let check = CGMutablePath()
    check.move(to: CGPoint(x: body.minX + body.width * 0.27, y: body.minY + body.height * 0.50))
    check.addLine(to: CGPoint(x: body.minX + body.width * 0.44, y: body.minY + body.height * 0.33))
    check.addLine(to: CGPoint(x: body.minX + body.width * 0.74, y: body.minY + body.height * 0.68))
    ctx.addPath(check)
    ctx.setStrokeColor(NSColor.white.cgColor)
    ctx.setLineWidth(body.width * 0.095)
    ctx.setLineCap(.round); ctx.setLineJoin(.round)
    ctx.strokePath()

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

var images: [[String: String]] = []
for size in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let name = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
        try! render(size * scale).write(to: URL(fileURLWithPath: outDir).appendingPathComponent(name))
        images.append(["idiom": "mac", "scale": "\(scale)x", "size": "\(size)x\(size)", "filename": name])
    }
}
let manifest: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let json = try! JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys])
try! json.write(to: URL(fileURLWithPath: outDir).appendingPathComponent("Contents.json"))
print("ok", images.count)
