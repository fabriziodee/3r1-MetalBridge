import AppKit

// An ICNS file is a header followed by size-tagged PNG records.
func sizeField(_ count: Int) -> Data {
    var value = UInt32(count).bigEndian
    return withUnsafeBytes(of: &value) { Data($0) }
}

let destination = URL(fileURLWithPath: CommandLine.arguments[1])
let variants = [
    ("icp4", 16), ("icp5", 32), ("icp6", 64),
    ("ic07", 128), ("ic08", 256), ("ic09", 512), ("ic10", 1024),
    ("ic11", 32), ("ic12", 64), ("ic13", 256), ("ic14", 512)
]
var records = Data()
for (type, pixels) in variants {
    guard let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
                                        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
          let context = NSGraphicsContext(bitmapImageRep: bitmap) else { exit(1) }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    let cg = context.cgContext
    cg.clear(CGRect(x: 0, y: 0, width: pixels, height: pixels))
    cg.scaleBy(x: CGFloat(pixels) / 1024, y: CGFloat(pixels) / 1024)
    let tile = NSBezierPath(roundedRect: NSRect(x: 52, y: 52, width: 920, height: 920), xRadius: 222, yRadius: 222)
    let ink = NSColor(srgbRed: 0.045, green: 0.09, blue: 0.10, alpha: 1)
    let teal = NSColor(srgbRed: 0.08, green: 0.32, blue: 0.29, alpha: 1)
    NSGradient(starting: ink, ending: teal)?.draw(in: tile, angle: 52)
    let strokes: [[NSPoint]] = [
        [NSPoint(x: 246, y: 372), NSPoint(x: 407, y: 652), NSPoint(x: 526, y: 447), NSPoint(x: 643, y: 652), NSPoint(x: 795, y: 391)],
        [NSPoint(x: 414, y: 333), NSPoint(x: 512, y: 333), NSPoint(x: 597, y: 474)]
    ]
    for (number, points) in strokes.enumerated() {
        let line = NSBezierPath()
        line.move(to: points[0])
        for point in points.dropFirst() { line.line(to: point) }
        line.lineWidth = number == 0 ? 53 : 29
        line.lineJoinStyle = .round
        line.lineCapStyle = .round
        NSColor(srgbRed: 0.39, green: 0.93, blue: 0.78, alpha: number == 0 ? 1 : 0.63).setStroke()
        line.stroke()
    }
    NSGraphicsContext.restoreGraphicsState()
    guard let png = bitmap.representation(using: .png, properties: [:]) else { exit(1) }
    records.append(contentsOf: type.utf8)
    records.append(sizeField(png.count + 8))
    records.append(png)
}
var icns = Data("icns".utf8)
icns.append(sizeField(records.count + 8))
icns.append(records)
try icns.write(to: destination, options: .atomic)
