import Cocoa

let output = CommandLine.arguments[1]
let sizes = [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)]
let ink = NSColor(red: 31.0 / 255, green: 34.0 / 255, blue: 51.0 / 255, alpha: 1)
let yellow = NSColor(red: 1, green: 210.0 / 255, blue: 63.0 / 255, alpha: 1)
let paper = NSColor(red: 1, green: 253.0 / 255, blue: 247.0 / 255, alpha: 1)
for (size, scale) in sizes {
    let pixels = size * scale
    let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    let context = NSGraphicsContext.current!.cgContext
    context.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    ink.setFill()
    NSBezierPath(roundedRect: NSRect(x: 70, y: 55, width: 884, height: 884), xRadius: 220, yRadius: 220).fill()
    let outer = NSBezierPath(roundedRect: NSRect(x: 70, y: 99, width: 884, height: 884), xRadius: 220, yRadius: 220)
    yellow.setFill()
    outer.fill()
    ink.setStroke()
    outer.lineWidth = 30
    outer.stroke()
    let circle = NSBezierPath(ovalIn: NSRect(x: 224, y: 205, width: 576, height: 576))
    paper.setFill()
    circle.fill()
    ink.setStroke()
    circle.lineWidth = 32
    circle.stroke()
    let hands = NSBezierPath()
    hands.lineWidth = 38
    hands.lineCapStyle = .round
    hands.lineJoinStyle = .round
    hands.move(to: NSPoint(x: 512, y: 687))
    hands.line(to: NSPoint(x: 512, y: 493))
    hands.line(to: NSPoint(x: 637, y: 410))
    hands.stroke()
    let top = NSBezierPath()
    top.lineWidth = 38
    top.lineCapStyle = .round
    top.move(to: NSPoint(x: 434, y: 863))
    top.line(to: NSPoint(x: 590, y: 863))
    top.move(to: NSPoint(x: 512, y: 863))
    top.line(to: NSPoint(x: 512, y: 785))
    top.move(to: NSPoint(x: 728, y: 742))
    top.line(to: NSPoint(x: 773, y: 787))
    top.stroke()
    ink.setFill()
    NSBezierPath(ovalIn: NSRect(x: 484, y: 465, width: 56, height: 56)).fill()
    NSGraphicsContext.restoreGraphicsState()
    let filename = "icon_\(size)x\(size)\(scale == 2 ? "@2x" : "").png"
    try bitmap.representation(using: .png, properties: [:])!.write(
        to: URL(fileURLWithPath: output).appendingPathComponent(filename))
}
