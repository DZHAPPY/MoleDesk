#!/usr/bin/env swift
import AppKit

func rgb(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        calibratedRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

func starPath(center: CGPoint, outer: CGFloat, innerRatio: CGFloat = 0.2, rotation: CGFloat = 0) -> NSBezierPath {
    let path = NSBezierPath()
    for index in 0..<8 {
        let angle = rotation + CGFloat(index) * .pi / 4
        let radius = index.isMultiple(of: 2) ? outer : outer * innerRatio
        let point = CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
        if index == 0 { path.move(to: point) } else { path.line(to: point) }
    }
    path.close()
    return path
}

func fillEllipse(_ rect: CGRect, color: NSColor, shadow: NSShadow? = nil) {
    let path = NSBezierPath(ovalIn: rect)
    if let shadow { NSGraphicsContext.current?.cgContext.setShadow(offset: shadow.shadowOffset, blur: shadow.shadowBlurRadius, color: shadow.shadowColor?.cgColor) }
    color.setFill()
    path.fill()
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
}

func strokeLine(from: CGPoint, to: CGPoint, color: NSColor, width: CGFloat) {
    let path = NSBezierPath()
    path.move(to: from)
    path.line(to: to)
    path.lineWidth = width
    path.lineCapStyle = .round
    color.setStroke()
    path.stroke()
}

func drawIcon(size: CGFloat) -> NSBitmapImageRep {
    let pixels = Int(size)
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bitmapFormat: [],
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    let context = NSGraphicsContext(bitmapImageRep: bitmap)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.cgContext.setAllowsAntialiasing(true)
    context.cgContext.setShouldAntialias(true)
    context.cgContext.scaleBy(x: size / 1024, y: size / 1024)

    // macOS-style rounded tile, leaving transparency outside its silhouette.
    let tile = NSRect(x: 70, y: 70, width: 884, height: 884)
    let tilePath = NSBezierPath(roundedRect: tile, xRadius: 208, yRadius: 208)
    tilePath.addClip()

    let background = NSGradient(colors: [rgb(0x174A3B), rgb(0x0C3027), rgb(0x061C17)])!
    background.draw(in: tilePath, angle: -54)

    // Ambient light gives the tile depth without adding visual noise.
    if let glow = NSGradient(starting: rgb(0x50E0B4, alpha: 0.34), ending: rgb(0x50E0B4, alpha: 0)) {
        glow.draw(fromCenter: CGPoint(x: 790, y: 786), radius: 0, toCenter: CGPoint(x: 790, y: 786), radius: 360, options: [])
    }
    if let glow = NSGradient(starting: rgb(0x2CB3A5, alpha: 0.20), ending: rgb(0x2CB3A5, alpha: 0)) {
        glow.draw(fromCenter: CGPoint(x: 190, y: 195), radius: 0, toCenter: CGPoint(x: 190, y: 195), radius: 380, options: [])
    }

    // Decorative rings behind the mascot.
    let ring = NSBezierPath(ovalIn: NSRect(x: 218, y: 202, width: 588, height: 588))
    ring.lineWidth = 2.5
    rgb(0xC8F7E3, alpha: 0.10).setStroke()
    ring.stroke()

    // Earth mound underneath the mole.
    fillEllipse(NSRect(x: 212, y: 222, width: 600, height: 128), color: rgb(0x03130F, alpha: 0.34))

    // Ears behind the head.
    fillEllipse(NSRect(x: 282, y: 556, width: 106, height: 106), color: rgb(0xD8BD96))
    fillEllipse(NSRect(x: 636, y: 556, width: 106, height: 106), color: rgb(0xD8BD96))
    fillEllipse(NSRect(x: 306, y: 580, width: 58, height: 58), color: rgb(0xDDA18D))
    fillEllipse(NSRect(x: 660, y: 580, width: 58, height: 58), color: rgb(0xDDA18D))

    // Head.
    let headShadow = NSShadow()
    headShadow.shadowOffset = CGSize(width: 0, height: -20)
    headShadow.shadowBlurRadius = 42
    headShadow.shadowColor = rgb(0x01110C, alpha: 0.44)
    let headPath = NSBezierPath(ovalIn: NSRect(x: 264, y: 300, width: 496, height: 386))
    NSGraphicsContext.current?.cgContext.setShadow(
        offset: headShadow.shadowOffset,
        blur: headShadow.shadowBlurRadius,
        color: headShadow.shadowColor?.cgColor
    )
    let headGradient = NSGradient(colors: [rgb(0xFFF8E8), rgb(0xF6E7CB), rgb(0xE8D0AA)])!
    headGradient.draw(in: headPath, angle: -78)
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)

    // Soft muzzle.
    let muzzle = NSBezierPath(ovalIn: NSRect(x: 389, y: 297, width: 248, height: 176))
    rgb(0xFFF4DE, alpha: 0.92).setFill()
    muzzle.fill()

    // Cheeks.
    fillEllipse(NSRect(x: 326, y: 438, width: 58, height: 46), color: rgb(0xE99C88, alpha: 0.34))
    fillEllipse(NSRect(x: 642, y: 438, width: 58, height: 46), color: rgb(0xE99C88, alpha: 0.34))

    // Eyes.
    let eyeColor = rgb(0x14241E)
    fillEllipse(NSRect(x: 386, y: 512, width: 56, height: 58), color: eyeColor)
    fillEllipse(NSRect(x: 584, y: 512, width: 56, height: 58), color: eyeColor)
    fillEllipse(NSRect(x: 398, y: 544, width: 16, height: 16), color: rgb(0xFFFFFF, alpha: 0.95))
    fillEllipse(NSRect(x: 596, y: 544, width: 16, height: 16), color: rgb(0xFFFFFF, alpha: 0.95))
    fillEllipse(NSRect(x: 424, y: 524, width: 7, height: 7), color: rgb(0xFFFFFF, alpha: 0.40))
    fillEllipse(NSRect(x: 622, y: 524, width: 7, height: 7), color: rgb(0xFFFFFF, alpha: 0.40))

    // Whiskers.
    let whisker = rgb(0x735846, alpha: 0.45)
    strokeLine(from: CGPoint(x: 420, y: 422), to: CGPoint(x: 338, y: 448), color: whisker, width: 5.5)
    strokeLine(from: CGPoint(x: 418, y: 403), to: CGPoint(x: 326, y: 402), color: whisker, width: 5.5)
    strokeLine(from: CGPoint(x: 423, y: 385), to: CGPoint(x: 342, y: 350), color: whisker, width: 5.5)
    strokeLine(from: CGPoint(x: 608, y: 422), to: CGPoint(x: 690, y: 448), color: whisker, width: 5.5)
    strokeLine(from: CGPoint(x: 610, y: 403), to: CGPoint(x: 702, y: 402), color: whisker, width: 5.5)
    strokeLine(from: CGPoint(x: 605, y: 385), to: CGPoint(x: 686, y: 350), color: whisker, width: 5.5)

    // Pink nose and a gentle smile.
    let noseShadow = NSShadow()
    noseShadow.shadowOffset = CGSize(width: 0, height: -5)
    noseShadow.shadowBlurRadius = 12
    noseShadow.shadowColor = rgb(0x762F27, alpha: 0.25)
    let nose = NSBezierPath(ovalIn: NSRect(x: 472, y: 395, width: 84, height: 61))
    NSGraphicsContext.current?.cgContext.setShadow(offset: noseShadow.shadowOffset, blur: noseShadow.shadowBlurRadius, color: noseShadow.shadowColor?.cgColor)
    rgb(0xEE8D7D).setFill()
    nose.fill()
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
    fillEllipse(NSRect(x: 491, y: 434, width: 26, height: 10), color: rgb(0xFFFFFF, alpha: 0.44))

    let smile = NSBezierPath()
    smile.move(to: CGPoint(x: 514, y: 396))
    smile.line(to: CGPoint(x: 514, y: 377))
    smile.curve(to: CGPoint(x: 461, y: 360), controlPoint1: CGPoint(x: 491, y: 363), controlPoint2: CGPoint(x: 478, y: 361))
    smile.move(to: CGPoint(x: 514, y: 377))
    smile.curve(to: CGPoint(x: 567, y: 360), controlPoint1: CGPoint(x: 537, y: 363), controlPoint2: CGPoint(x: 550, y: 361))
    smile.lineWidth = 6.5
    smile.lineCapStyle = .round
    rgb(0x5C4337, alpha: 0.78).setStroke()
    smile.stroke()

    // Two little digging paws at the bottom edge.
    let pawLeft = NSBezierPath(ovalIn: NSRect(x: 340, y: 246, width: 134, height: 86))
    let pawRight = NSBezierPath(ovalIn: NSRect(x: 552, y: 246, width: 134, height: 86))
    let pawGradient = NSGradient(colors: [rgb(0xFFF5DF), rgb(0xE9D0A8)])!
    NSGraphicsContext.current?.cgContext.setShadow(offset: CGSize(width: 0, height: -8), blur: 18, color: rgb(0x021911, alpha: 0.30).cgColor)
    pawGradient.draw(in: pawLeft, angle: -70)
    pawGradient.draw(in: pawRight, angle: -70)
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)
    for offset in [0, 35, 70] {
        strokeLine(from: CGPoint(x: 388 + CGFloat(offset), y: 273), to: CGPoint(x: 386 + CGFloat(offset), y: 301), color: rgb(0x80654F, alpha: 0.40), width: 5)
        strokeLine(from: CGPoint(x: 600 + CGFloat(offset), y: 273), to: CGPoint(x: 598 + CGFloat(offset), y: 301), color: rgb(0x80654F, alpha: 0.40), width: 5)
    }

    // Cleanup sparkles.
    let starShadow = NSShadow()
    starShadow.shadowOffset = CGSize(width: 0, height: 0)
    starShadow.shadowBlurRadius = 28
    starShadow.shadowColor = rgb(0xFFD06A, alpha: 0.5)
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 28, color: rgb(0xFFD06A, alpha: 0.55).cgColor)
    let bigStar = starPath(center: CGPoint(x: 786, y: 766), outer: 67, innerRatio: 0.19, rotation: .pi / 2)
    let starGradient = NSGradient(colors: [rgb(0xFFF3B6), rgb(0xFFC85C)])!
    starGradient.draw(in: bigStar, angle: -65)
    NSGraphicsContext.current?.cgContext.setShadow(offset: .zero, blur: 0, color: nil)

    let smallStar = starPath(center: CGPoint(x: 865, y: 644), outer: 26, innerRatio: 0.18, rotation: .pi / 2)
    rgb(0xFFE6A1, alpha: 0.94).setFill()
    smallStar.fill()
    let tinyStar = starPath(center: CGPoint(x: 690, y: 830), outer: 18, innerRatio: 0.17, rotation: .pi / 2)
    rgb(0xFFF5D0, alpha: 0.80).setFill()
    tinyStar.fill()

    // Subtle inner rim.
    let rim = NSBezierPath(roundedRect: tile.insetBy(dx: 3, dy: 3), xRadius: 205, yRadius: 205)
    rim.lineWidth = 3
    rgb(0xFFFFFF, alpha: 0.10).setStroke()
    rim.stroke()

    NSGraphicsContext.restoreGraphicsState()
    return bitmap
}

let args = CommandLine.arguments
guard args.count >= 2 else {
    fputs("usage: make_icon <output-directory>\n", stderr)
    exit(2)
}
let outputDirectory = URL(fileURLWithPath: args[1], isDirectory: true)
try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)

let entries: [(name: String, pixels: Int)] = [
    ("icon_16x16.png", 16),
    ("icon_16x16@2x.png", 32),
    ("icon_32x32.png", 32),
    ("icon_32x32@2x.png", 64),
    ("icon_128x128.png", 128),
    ("icon_128x128@2x.png", 256),
    ("icon_256x256.png", 256),
    ("icon_256x256@2x.png", 512),
    ("icon_512x512.png", 512),
    ("icon_512x512@2x.png", 1024)
]

for entry in entries {
    let bitmap = drawIcon(size: CGFloat(entry.pixels))
    guard let data = bitmap.representation(using: .png, properties: [:]) else {
        fputs("failed to encode \(entry.name)\n", stderr)
        exit(1)
    }
    try data.write(to: outputDirectory.appendingPathComponent(entry.name))
}
print("icon set written to \(outputDirectory.path)")
