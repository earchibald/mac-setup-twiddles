#!/usr/bin/env swift
// Draws the app icon, a purple boot with a bootstrap on light gray,
// and writes the asset catalog's icon set.
// Usage: swift scripts/make-icon.swift

import AppKit

let iconSet = URL(fileURLWithPath: "Sources/Twiddles/Assets.xcassets/AppIcon.appiconset")

func purple(_ brightness: CGFloat) -> NSColor {
    NSColor(calibratedHue: 0.74, saturation: 0.62, brightness: brightness, alpha: 1)
}

/// Draws the icon on a 1024-point canvas with the origin at the bottom left.
func drawIcon() {
    // The macOS icon grid: an 824-point rounded square centred on the canvas.
    let body = NSRect(x: 100, y: 100, width: 824, height: 824)
    let shape = NSBezierPath(roundedRect: body, xRadius: 185, yRadius: 185)

    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
    shadow.shadowBlurRadius = 20
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.set()
    NSColor.white.setFill()
    shape.fill()
    NSGraphicsContext.restoreGraphicsState()

    NSGradient(starting: NSColor(white: 0.97, alpha: 1), ending: NSColor(white: 0.85, alpha: 1))!
        .draw(in: shape, angle: -90)

    // The boot is drawn toe-right, then nudged so it sits optically centred.
    let nudge = NSAffineTransform()
    nudge.translateX(by: -40, yBy: -30)
    nudge.concat()

    // The bootstrap: a pull loop at the back of the cuff, tucked behind the boot.
    let strap = NSBezierPath(ovalIn: NSRect(x: 322, y: 716, width: 92, height: 132))
    strap.lineWidth = 30
    purple(0.5).setStroke()
    strap.stroke()

    let boot = NSBezierPath()
    boot.move(to: NSPoint(x: 330, y: 770))  // back of the cuff
    boot.line(to: NSPoint(x: 572, y: 770))  // front of the cuff
    boot.curve(  // down the front of the shaft to the instep
        to: NSPoint(x: 590, y: 480), controlPoint1: NSPoint(x: 566, y: 660), controlPoint2: NSPoint(x: 566, y: 540))
    boot.curve(  // over the foot to the toe cap
        to: NSPoint(x: 760, y: 400), controlPoint1: NSPoint(x: 615, y: 440), controlPoint2: NSPoint(x: 700, y: 425))
    boot.curve(  // round the toe
        to: NSPoint(x: 806, y: 318), controlPoint1: NSPoint(x: 800, y: 384), controlPoint2: NSPoint(x: 806, y: 350))
    boot.line(to: NSPoint(x: 806, y: 300))
    boot.curve(to: NSPoint(x: 786, y: 280), controlPoint1: NSPoint(x: 806, y: 288), controlPoint2: NSPoint(x: 798, y: 280))
    boot.line(to: NSPoint(x: 470, y: 280))  // along the sole to the arch
    boot.line(to: NSPoint(x: 456, y: 240))  // down the front of the heel
    boot.line(to: NSPoint(x: 336, y: 240))  // under the heel
    boot.curve(to: NSPoint(x: 316, y: 260), controlPoint1: NSPoint(x: 324, y: 240), controlPoint2: NSPoint(x: 316, y: 248))
    boot.curve(  // up the back of the shaft
        to: NSPoint(x: 330, y: 770), controlPoint1: NSPoint(x: 316, y: 440), controlPoint2: NSPoint(x: 340, y: 600))
    boot.close()

    NSGradient(starting: purple(0.86), ending: purple(0.66))!.draw(in: boot, angle: -90)

    // Sole, heel and cuff band in a darker shade, clipped to the boot.
    boot.addClip()
    purple(0.42).setFill()
    NSRect(x: 300, y: 230, width: 520, height: 82).fill()
    purple(0.56).setFill()
    NSRect(x: 300, y: 690, width: 300, height: 26).fill()
}

func render(pixels: Int) -> Data {
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let scale = NSAffineTransform()
    scale.scale(by: CGFloat(pixels) / 1024)
    scale.concat()
    drawIcon()
    NSGraphicsContext.restoreGraphicsState()
    return bitmap.representation(using: .png, properties: [:])!
}

var images: [[String: String]] = []
for points in [16, 32, 128, 256, 512] {
    for factor in [1, 2] {
        let name = "icon_\(points)x\(points)\(factor == 2 ? "@2x" : "").png"
        try render(pixels: points * factor).write(to: iconSet.appendingPathComponent(name))
        images.append(["idiom": "mac", "size": "\(points)x\(points)", "scale": "\(factor)x", "filename": name])
    }
}

let contents: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
try JSONSerialization.data(withJSONObject: contents, options: [.prettyPrinted, .sortedKeys])
    .write(to: iconSet.appendingPathComponent("Contents.json"))
print("Wrote \(images.count) images to \(iconSet.path)")
