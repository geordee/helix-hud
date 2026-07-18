// Renders the app icon: SF Symbol "keyboard" on a dark rounded-rect tile.
// Emits Icon.iconset/ with every size iconutil needs. Run via `make icon`.
import AppKit

func render(pixels: Int) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: pixels, pixelsHigh: pixels,
        bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
        colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    defer { NSGraphicsContext.restoreGraphicsState() }

    let size = CGFloat(pixels)
    // Apple's icon grid: content tile inset ~9.6%, corner radius ~22.4% of tile
    let inset = size * 0.096
    let tile = NSRect(x: inset, y: inset, width: size - inset * 2, height: size - inset * 2)
    let path = NSBezierPath(roundedRect: tile, xRadius: tile.width * 0.224, yRadius: tile.width * 0.224)
    let gradient = NSGradient(
        starting: NSColor(calibratedRed: 0.13, green: 0.14, blue: 0.16, alpha: 1),
        ending: NSColor(calibratedRed: 0.24, green: 0.25, blue: 0.28, alpha: 1)
    )!
    gradient.draw(in: path, angle: 90)

    let config = NSImage.SymbolConfiguration(pointSize: size * 0.4, weight: .medium)
        .applying(.init(paletteColors: [NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.26, alpha: 1)]))
    let symbol = NSImage(systemSymbolName: "keyboard", accessibilityDescription: nil)!
        .withSymbolConfiguration(config)!
    let aspect = symbol.size.height / symbol.size.width
    let width = tile.width * 0.66
    let height = width * aspect
    symbol.draw(in: NSRect(
        x: (size - width) / 2, y: (size - height) / 2, width: width, height: height))
    return rep
}

let iconset = URL(fileURLWithPath: "Icon.iconset")
try? FileManager.default.removeItem(at: iconset)
try! FileManager.default.createDirectory(at: iconset, withIntermediateDirectories: true)

let entries: [(name: String, pixels: Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024),
]
for entry in entries {
    let rep = render(pixels: entry.pixels)
    let data = rep.representation(using: .png, properties: [:])!
    try! data.write(to: iconset.appendingPathComponent("\(entry.name).png"))
}
print("Wrote \(entries.count) images to Icon.iconset")
