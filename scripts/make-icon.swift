// Generates packaging/AppIcon.icns.
// Run:  swift scripts/make-icon.swift
// Draws a rounded-square gradient tile with a circular "swap" glyph,
// writes a 1024px master PNG, then builds the .icns via sips + iconutil.

import AppKit

let size = 1024
let workDir = FileManager.default.currentDirectoryPath
let packagingDir = "\(workDir)/packaging"
let iconsetDir = "\(packagingDir)/AppIcon.iconset"
let masterPNG = "\(packagingDir)/icon-1024.png"

try? FileManager.default.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)

guard let rep = NSBitmapImageRep(
    bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size,
    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
) else { fatalError("could not create bitmap") }

NSGraphicsContext.saveGraphicsState()
NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
guard let cg = NSGraphicsContext.current?.cgContext else { fatalError("no cg context") }

let s = CGFloat(size)
let center = CGPoint(x: s / 2, y: s / 2)

// Background: rounded square with an indigo→violet gradient (matches the app's header glyph).
let inset: CGFloat = s * 0.06 // macOS icons float inside the canvas
let tile = CGRect(x: inset, y: inset, width: s - inset * 2, height: s - inset * 2)
let corner = tile.width * 0.229
let tilePath = NSBezierPath(roundedRect: tile, xRadius: corner, yRadius: corner)
tilePath.addClip()

let gradient = NSGradient(
    colors: [
        NSColor(calibratedRed: 0.42, green: 0.36, blue: 0.99, alpha: 1),
        NSColor(calibratedRed: 0.56, green: 0.27, blue: 0.93, alpha: 1),
    ]
)!
gradient.draw(in: tile, angle: -90)

// Soft radial highlight near the top for depth.
let highlight = NSGradient(
    starting: NSColor(calibratedWhite: 1, alpha: 0.18),
    ending: NSColor(calibratedWhite: 1, alpha: 0)
)!
highlight.draw(
    fromCenter: CGPoint(x: center.x, y: s * 0.85), radius: 0,
    toCenter: CGPoint(x: center.x, y: s * 0.85), radius: s * 0.7,
    options: []
)

// Glyph: two arcs chasing each other in a circle (account swap).
let radius = s * 0.26
let lineWidth = s * 0.072
NSColor.white.setStroke()
NSColor.white.setFill()

func deg(_ d: CGFloat) -> CGFloat { d * .pi / 180 }

for flip in [false, true] {
    let rotate: CGFloat = flip ? 180 : 0

    // Arc from 160° down to 20° (clockwise through the top).
    let arc = NSBezierPath()
    arc.lineWidth = lineWidth
    arc.lineCapStyle = .round
    arc.appendArc(
        withCenter: center, radius: radius,
        startAngle: 160 + rotate, endAngle: 20 + rotate, clockwise: true
    )
    arc.stroke()

    // Arrowhead continuing the arc's direction of travel at its end.
    let theta = deg(20 + rotate)
    let tip = CGPoint(x: center.x + radius * cos(theta), y: center.y + radius * sin(theta))
    let travel = CGPoint(x: sin(theta), y: -cos(theta)) // tangent, clockwise
    let radial = CGPoint(x: cos(theta), y: sin(theta))

    let apexLen = s * 0.105
    let baseHalf = s * 0.062
    let arrow = NSBezierPath()
    arrow.move(to: CGPoint(x: tip.x + travel.x * apexLen, y: tip.y + travel.y * apexLen))
    arrow.line(to: CGPoint(x: tip.x + radial.x * baseHalf, y: tip.y + radial.y * baseHalf))
    arrow.line(to: CGPoint(x: tip.x - radial.x * baseHalf, y: tip.y - radial.y * baseHalf))
    arrow.close()
    arrow.fill()
}

_ = cg // keep reference alive through drawing
NSGraphicsContext.restoreGraphicsState()

guard let png = rep.representation(using: .png, properties: [:]) else { fatalError("no png data") }
try png.write(to: URL(fileURLWithPath: masterPNG))
print("wrote \(masterPNG)")

// Build the iconset from the master.
let variants: [(name: String, px: Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
]

func run(_ args: [String]) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    p.arguments = args
    try! p.run()
    p.waitUntilExit()
    guard p.terminationStatus == 0 else { fatalError("failed: \(args.joined(separator: " "))") }
}

for v in variants {
    run(["sips", "-z", "\(v.px)", "\(v.px)", masterPNG,
         "--out", "\(iconsetDir)/\(v.name).png"])
}
run(["iconutil", "-c", "icns", iconsetDir, "-o", "\(packagingDir)/AppIcon.icns"])
print("wrote \(packagingDir)/AppIcon.icns")
