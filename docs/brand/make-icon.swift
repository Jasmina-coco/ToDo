import Foundation
import CoreGraphics
import CoreImage
import ImageIO
import UniformTypeIdentifiers

let src = CommandLine.arguments[1], out = CommandLine.arguments[2]
let isrc = CGImageSourceCreateWithURL(URL(fileURLWithPath: src) as CFURL, nil)!
let img = CGImageSourceCreateImageAtIndex(isrc, 0, nil)!
let w = img.width, h = img.height
// Read pixels.
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
var px = [UInt8](repeating: 0, count: w * h * 4)
let ctx = CGContext(data: &px, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: cs,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
// The tile = clearly coloured pixels (saturation), not the white/grey background or shadow.
func sat(_ x: Int, _ y: Int) -> Int {
    let i = (y * w + x) * 4
    let r = Int(px[i]), g = Int(px[i+1]), b = Int(px[i+2])
    return max(r, g, b) - min(r, g, b)
}
var minX = w, maxX = 0, minY = h, maxY = 0
// Scan the middle row/column only so soft shadow at corners doesn't widen the box.
for x in 0..<w where sat(x, h/2) > 40 { minX = min(minX, x); maxX = max(maxX, x) }
for y in 0..<h where sat(w/2, y) > 40 { minY = min(minY, y); maxY = max(maxY, y) }
print("tile (bitmap rows from bottom):", minX, minY, maxX, maxY)
let inset = 4
// Square crop (no stretching): side = tile width, centred on the tile vertically.
let side = maxX - minX - 2*inset
let cy = (minY + maxY) / 2
let tile = img.cropping(to: CGRect(x: minX + inset, y: cy - side/2, width: side, height: side))!
// Gentle polish: a touch more colour and contrast, light sharpening.
let ci = CIImage(cgImage: tile)
let cc = ci.applyingFilter("CIColorControls", parameters: ["inputSaturation": 1.08, "inputContrast": 1.04, "inputBrightness": 0.005])
    .applyingFilter("CISharpenLuminance", parameters: ["inputSharpness": 0.35])
let cictx = CIContext()
let polished = cictx.createCGImage(cc, from: ci.extent)!

// macOS icon grid: 1024 canvas, 824 tile, corner ≈ 185, soft shadow.
let S = 1024, T: CGFloat = 824, R: CGFloat = 185
let o = CGContext(data: nil, width: S, height: S, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let rect = CGRect(x: (CGFloat(S) - T) / 2, y: (CGFloat(S) - T) / 2 + 8, width: T, height: T)
let path = CGPath(roundedRect: rect, cornerWidth: R, cornerHeight: R, transform: nil)
o.saveGState()
o.setShadow(offset: CGSize(width: 0, height: -10), blur: 28, color: CGColor(gray: 0, alpha: 0.28))
o.addPath(path); o.setFillColor(CGColor(red: 0.75, green: 0.6, blue: 0.9, alpha: 1)); o.fillPath()
o.restoreGState()
o.saveGState()
o.addPath(path); o.clip()
o.interpolationQuality = .high
o.draw(polished, in: rect)
o.restoreGState()
let dest = CGImageDestinationCreateWithURL(URL(fileURLWithPath: out) as CFURL, UTType.png.identifier as CFString, 1, nil)!
CGImageDestinationAddImage(dest, o.makeImage()!, nil)
CGImageDestinationFinalize(dest)
print("ok")
