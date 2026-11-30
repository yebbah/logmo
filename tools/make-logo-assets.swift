// Builds every logo asset from the designer's source image (assets/brand/logmo-logo-source.png: a white rounded tile holding a
// circular mark with a wave and the word "logmo"). Run from the repo root:
//   swiftc tools/make-logo-assets.swift -o /tmp/make-logo-assets && /tmp/make-logo-assets assets/brand/logmo-logo-source.png logmo/Assets.xcassets
// Writes: AppIcon.appiconset/AppIcon.png (1024, mark and wordmark on white, full bleed: iOS rounds the corners),
//         LogoMark.imageset/LogoMark@2x.png, @3x.png (the mark alone on white, for the in-app logo),
//         LaunchLogo.imageset/LaunchLogo@2x.png, @3x.png (the mark on a white rounded tile, for the launch screen).
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3, let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
      let source = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("usage: make-logo-assets <source.png> <Assets.xcassets>") }
let assets = URL(fileURLWithPath: args[2])
let space = CGColorSpace(name: CGColorSpace.sRGB)!

/// The source has a faint haze around the artwork. Anything that is almost white becomes white, so the icon's ground is clean.
func whitened(_ img: CGImage) -> CGImage {
    let w = img.width, h = img.height
    let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: space,
                        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    ctx.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
    let px = ctx.data!.assumingMemoryBound(to: UInt8.self)
    for i in 0..<(w * h) {
        let o = i * 4
        if px[o] >= 243 && px[o + 1] >= 243 && px[o + 2] >= 243 { px[o] = 255; px[o + 1] = 255; px[o + 2] = 255 }
    }
    return ctx.makeImage()!
}

func write(_ img: CGImage, to url: URL) {
    try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, img, nil)
    precondition(CGImageDestinationFinalize(dest))
}

func canvas(_ size: Int, alpha: Bool) -> CGContext {
    CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: space,
              bitmapInfo: (alpha ? CGImageAlphaInfo.premultipliedLast : CGImageAlphaInfo.noneSkipLast).rawValue)!
}

let image = whitened(source)

// Regions of the source, in its pixels (top-left origin).
let cardSquare = CGRect(x: 100, y: 106, width: 1045, height: 1045)        // the tile's square interior
let content = CGRect(x: 225, y: 185, width: 810, height: 885)             // the mark and the wordmark (no shadow, no tile edge)
let markRect = CGRect(x: 300, y: 190, width: 640, height: 615)             // the circle and wave alone (stops above the wordmark)

// App icon: the content, in the same place relative to the tile, on pure white.
do {
    let s = 1024, ctx = canvas(s, alpha: false)
    ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
    let k = CGFloat(s) / cardSquare.width * 0.92                             // a little air round the artwork
    let cx = CGFloat(s) / 2, cy = CGFloat(s) / 2
    let crop = image.cropping(to: content)!
    ctx.interpolationQuality = .high
    ctx.draw(crop, in: CGRect(x: cx - content.width * k / 2, y: cy - content.height * k / 2, width: content.width * k, height: content.height * k))
    write(ctx.makeImage()!, to: assets.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))
}

// The mark alone on white (square), and on a rounded white tile for the launch screen.
func markTile(_ size: Int, rounded: Bool, to url: URL) {
    let ctx = canvas(size, alpha: rounded), s = CGFloat(size)
    if rounded { ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerWidth: s * 0.225, cornerHeight: s * 0.225, transform: nil)); ctx.clip() }
    ctx.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)); ctx.fill(CGRect(x: 0, y: 0, width: s, height: s))
    let w = s * 0.86
    ctx.interpolationQuality = .high
    let hgt = w * markRect.height / markRect.width
    ctx.draw(image.cropping(to: markRect)!, in: CGRect(x: (s - w) / 2, y: (s - hgt) / 2, width: w, height: hgt))
    write(ctx.makeImage()!, to: url)
}
markTile(264, rounded: false, to: assets.appendingPathComponent("LogoMark.imageset/LogoMark@2x.png"))
markTile(396, rounded: false, to: assets.appendingPathComponent("LogoMark.imageset/LogoMark@3x.png"))
markTile(264, rounded: true, to: assets.appendingPathComponent("LaunchLogo.imageset/LaunchLogo@2x.png"))
markTile(396, rounded: true, to: assets.appendingPathComponent("LaunchLogo.imageset/LaunchLogo@3x.png"))
print("wrote logo assets to \(assets.path)")
