// Builds every logo asset from the designer's source image (assets/brand/logmo-logo-source.png: a ring around a wave with three
// readings, and the word "logmo" under it, on a transparent or white ground). Run from the repo root:
//   swiftc tools/make-logo-assets.swift -o /tmp/make-logo-assets && /tmp/make-logo-assets assets/brand/logmo-logo-source.png logmo/Assets.xcassets
// Writes: AppIcon.appiconset/AppIcon.png (1024, the ring and wave on a navy gradient, full bleed: iOS rounds the corners),
//         LogoMark.imageset/LogoMark@2x.png, @3x.png (the same on a rounded tile, for the in-app logo),
//         LaunchLogo.imageset/LaunchLogo@2x.png, @3x.png (the same tile, for the launch screen).
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let args = CommandLine.arguments
guard args.count >= 3, let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: args[1]) as CFURL, nil),
      let source = CGImageSourceCreateImageAtIndex(src, 0, nil) else { fatalError("usage: make-logo-assets <source.png> <Assets.xcassets>") }
let assets = URL(fileURLWithPath: args[2])
let space = CGColorSpace(name: CGColorSpace.sRGB)!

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

// The artwork has a transparent ground, so it can sit on any background. The icon and the tiles use a navy-to-blue gradient.
let image = source
let navy = CGColor(srgbRed: 7 / 255, green: 22 / 255, blue: 70 / 255, alpha: 1)
let blue = CGColor(srgbRed: 3 / 255, green: 74 / 255, blue: 168 / 255, alpha: 1)

// The ring and wave, without the wordmark, in the source's pixels (top-left origin).
let markRect = CGRect(x: 265, y: 120, width: 710, height: 700)

/// The ring and wave centred on the gradient. `rounded`: a tile with alpha corners (launch and in-app); otherwise full bleed, and iOS
/// rounds the corners of the app icon itself.
func tile(_ size: Int, rounded: Bool, to url: URL) {
    let ctx = canvas(size, alpha: rounded), s = CGFloat(size)
    if rounded { ctx.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: s, height: s), cornerWidth: s * 0.225, cornerHeight: s * 0.225, transform: nil)); ctx.clip() }
    let g = CGGradient(colorsSpace: space, colors: [navy, blue] as CFArray, locations: nil)!
    ctx.drawLinearGradient(g, start: CGPoint(x: 0, y: s), end: CGPoint(x: s, y: 0), options: [])
    let w = s * 0.72, hgt = w * markRect.height / markRect.width
    ctx.interpolationQuality = .high
    ctx.draw(image.cropping(to: markRect)!, in: CGRect(x: (s - w) / 2, y: (s - hgt) / 2, width: w, height: hgt))
    write(ctx.makeImage()!, to: url)
}
tile(1024, rounded: false, to: assets.appendingPathComponent("AppIcon.appiconset/AppIcon.png"))
tile(264, rounded: true, to: assets.appendingPathComponent("LogoMark.imageset/LogoMark@2x.png"))
tile(396, rounded: true, to: assets.appendingPathComponent("LogoMark.imageset/LogoMark@3x.png"))
tile(264, rounded: true, to: assets.appendingPathComponent("LaunchLogo.imageset/LaunchLogo@2x.png"))
tile(396, rounded: true, to: assets.appendingPathComponent("LaunchLogo.imageset/LaunchLogo@3x.png"))
print("wrote logo assets to \(assets.path)")
