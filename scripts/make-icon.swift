// Zeichnet das App-Icon in allen Größen und baut daraus eine .icns-Datei.
// Aufruf: swift scripts/make-icon.swift Support/AppIcon.icns [vorschau.png]
import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers

let arguments = CommandLine.arguments
let output = URL(fileURLWithPath: arguments.count > 1 ? arguments[1] : "Support/AppIcon.icns")
let preview = arguments.count > 2 ? URL(fileURLWithPath: arguments[2]) : nil
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> CGColor {
    CGColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha)
}

func gradient(_ stops: [(CGFloat, CGColor)]) -> CGGradient {
    CGGradient(colorsSpace: sRGB, colors: stops.map(\.1) as CFArray, locations: stops.map(\.0))!
}

/// Superellipse (n = 5) – kommt der „continuous corner“-Form der macOS-Icons sehr nahe.
func squircle(_ rect: CGRect) -> CGPath {
    let path = CGMutablePath()
    let exponent: CGFloat = 2 / 5
    for step in 0...1440 {
        let angle = CGFloat(step) / 1440 * 2 * .pi
        let (c, s) = (cos(angle), sin(angle))
        let point = CGPoint(
            x: rect.midX + rect.width / 2 * copysign(pow(abs(c), exponent), c),
            y: rect.midY + rect.height / 2 * copysign(pow(abs(s), exponent), s))
        step == 0 ? path.move(to: point) : path.addLine(to: point)
    }
    path.closeSubpath()
    return path
}

/// Entwurf auf 1024 × 1024 mit y nach unten; `scale` braucht es nur für Schatten (die ignorieren die Transformation).
func draw(in ctx: CGContext, scale: CGFloat) {
    // Apple-Raster: 824er Grundform mit 100 px Rand für den Schatten.
    let shape = squircle(CGRect(x: 100, y: 100, width: 824, height: 824))

    // Schatten unter der Grundform
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * scale), blur: 26 * scale, color: color(0x000000, 0.30))
    ctx.addPath(shape)
    ctx.setFillColor(color(0xF2545B))
    ctx.fillPath()
    ctx.restoreGState()

    // Verlauf von Orange über Korall zu Himbeere, dazu ein Lichtschein oben links
    ctx.saveGState()
    ctx.addPath(shape)
    ctx.clip()
    ctx.drawLinearGradient(
        gradient([(0, color(0xFFA94D)), (0.52, color(0xF2545B)), (1, color(0xB4307F))]),
        start: CGPoint(x: 200, y: 100), end: CGPoint(x: 824, y: 924), options: [])
    ctx.drawRadialGradient(
        gradient([(0, color(0xFFFFFF, 0.34)), (1, color(0xFFFFFF, 0))]),
        startCenter: CGPoint(x: 310, y: 130), startRadius: 0,
        endCenter: CGPoint(x: 310, y: 130), endRadius: 760, options: [])
    ctx.drawLinearGradient(
        gradient([(0, color(0x000000, 0)), (1, color(0x2A0020, 0.18))]),
        start: CGPoint(x: 512, y: 560), end: CGPoint(x: 512, y: 924), options: [])
    // Feine helle Innenkante
    ctx.addPath(shape)
    ctx.setStrokeColor(color(0xFFFFFF, 0.22))
    ctx.setLineWidth(7)
    ctx.strokePath()
    ctx.restoreGState()

    // Branch-Symbol: Hauptlinie mit zwei Commits, Abzweig mit einem Commit
    let top = CGPoint(x: 392, y: 318)
    let bottom = CGPoint(x: 392, y: 706)
    let branch = CGPoint(x: 632, y: 418)
    let outer: CGFloat = 76
    let inner: CGFloat = 36

    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -9 * scale), blur: 24 * scale, color: color(0x4A0A2A, 0.45))
    ctx.beginTransparencyLayer(auxiliaryInfo: nil)

    ctx.setStrokeColor(color(0xFFFFFF))
    ctx.setLineWidth(58)
    ctx.setLineCap(.round)
    ctx.move(to: top)
    ctx.addLine(to: bottom)
    ctx.move(to: branch)
    ctx.addCurve(to: CGPoint(x: 392, y: 640), control1: CGPoint(x: 632, y: 560), control2: CGPoint(x: 392, y: 520))
    ctx.strokePath()

    ctx.setFillColor(color(0xFFFFFF))
    for center in [top, bottom, branch] {
        ctx.fillEllipse(in: CGRect(x: center.x - outer, y: center.y - outer, width: outer * 2, height: outer * 2))
    }
    // Commits als Ringe: Mitte ausstanzen, damit der Verlauf durchscheint.
    ctx.setBlendMode(.destinationOut)
    for center in [top, bottom, branch] {
        ctx.fillEllipse(in: CGRect(x: center.x - inner, y: center.y - inner, width: inner * 2, height: inner * 2))
    }

    ctx.endTransparencyLayer()
    ctx.restoreGState()
}

func renderPNG(size: Int, to url: URL) throws {
    let ctx = CGContext(
        data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let scale = CGFloat(size) / 1024
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: scale, y: -scale)
    draw(in: ctx, scale: scale)

    let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, ctx.makeImage()!, nil)
    guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
}

let iconset = FileManager.default.temporaryDirectory.appending(path: "AppIcon-\(UUID().uuidString).iconset")
try FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: iconset) }

for (points, factor) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let name = "icon_\(points)x\(points)\(factor == 2 ? "@2x" : "").png"
    try renderPNG(size: points * factor, to: iconset.appending(path: name))
}
if let preview { try renderPNG(size: 1024, to: preview) }

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", "-o", output.path, iconset.path]
try iconutil.run()
iconutil.waitUntilExit()
guard iconutil.terminationStatus == 0 else { exit(iconutil.terminationStatus) }
print("Icon geschrieben: \(output.path)")
