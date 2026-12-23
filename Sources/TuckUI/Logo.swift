import AppKit
import SwiftUI

/// The Tuck mark: a card tucked into a pocket. Drawn in code, so it is sharp at every size.
public enum Logo {
    /// Draws the mark to fill `r`. The gap between card and pocket shows whatever is behind the mark.
    static func mark(in r: CGRect, pocket: NSColor, card: NSColor, _ c: CGContext) {
        func x(_ v: CGFloat) -> CGFloat { r.minX + v * r.width }
        func y(_ v: CGFloat) -> CGFloat { r.minY + v * r.height }
        let front = CGMutablePath()
        let bend = r.width * 0.2
        front.move(to: CGPoint(x: x(0), y: y(0.54)))
        front.addCurve(
            to: CGPoint(x: x(1), y: y(0.54)), control1: CGPoint(x: x(0.28), y: y(0.36)),
            control2: CGPoint(x: x(0.72), y: y(0.36)))
        front.addArc(tangent1End: CGPoint(x: x(1), y: y(0)), tangent2End: CGPoint(x: x(0), y: y(0)), radius: bend)
        front.addArc(tangent1End: CGPoint(x: x(0), y: y(0)), tangent2End: CGPoint(x: x(0), y: y(0.54)), radius: bend)
        front.closeSubpath()
        c.saveGState()
        c.beginTransparencyLayer(auxiliaryInfo: nil)
        // The card leans a little, so it reads as something slipped into a pocket.
        let sheet = CGRect(x: -r.width * 0.31, y: -r.height * 0.4, width: r.width * 0.62, height: r.height * 0.86)
        var lean = CGAffineTransform(translationX: x(0.5), y: y(0.5)).rotated(by: -.pi / 15)
        c.addPath(CGPath(roundedRect: sheet, cornerWidth: r.width * 0.1, cornerHeight: r.width * 0.1, transform: &lean))
        c.setFillColor(card.cgColor)
        c.fillPath()
        c.setBlendMode(.clear)
        c.addPath(front)
        c.setLineWidth(r.width * 0.14)
        c.setLineJoin(.round)
        c.drawPath(using: .fillStroke)
        c.setBlendMode(.normal)
        c.addPath(front)
        c.setFillColor(pocket.cgColor)
        c.fillPath()
        c.endTransparencyLayer()
        c.restoreGState()
    }

    /// The app icon on Apple's grid: a rounded square with a margin around it.
    static func icon(in r: CGRect, _ c: CGContext) {
        let tile = r.insetBy(dx: r.width * 0.098, dy: r.height * 0.098)
        let corner = tile.width * 0.225
        c.saveGState()
        c.addPath(CGPath(roundedRect: tile, cornerWidth: corner, cornerHeight: corner, transform: nil))
        c.clip()
        let colors = [
            NSColor(srgbRed: 0.36, green: 0.56, blue: 1, alpha: 1).cgColor,
            NSColor(srgbRed: 0.13, green: 0.33, blue: 0.91, alpha: 1).cgColor,
        ]
        let blend = CGGradient(
            colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: colors as CFArray, locations: [0, 1])!
        c.drawLinearGradient(blend, start: CGPoint(x: 0, y: tile.maxY), end: CGPoint(x: 0, y: tile.minY), options: [])
        c.restoreGState()
        mark(
            in: tile.insetBy(dx: tile.width * 0.24, dy: tile.height * 0.23), pocket: .white,
            card: NSColor.white.withAlphaComponent(0.62), c)
    }

    static func iconImage(_ size: CGFloat) -> NSImage { draw(CGSize(width: size, height: size)) { icon(in: $0, $1) } }

    /// One colour, so macOS can tint it for light, dark and highlighted menu bars.
    static var menuBar: NSImage {
        let image = draw(CGSize(width: 18, height: 18)) {
            mark(in: $0.insetBy(dx: 2, dy: 1.5), pocket: .black, card: .black, $1)
        }
        image.isTemplate = true
        image.accessibilityDescription = "Tuck menu"
        return image
    }
    private static func draw(_ size: CGSize, _ body: @escaping (CGRect, CGContext) -> Void) -> NSImage {
        NSImage(size: size, flipped: false) { r in
            if let c = NSGraphicsContext.current?.cgContext { body(r, c) }
            return true
        }
    }

    /// The image files that `iconutil` turns into the app icon.
    public static func saveIconSet(to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for points in [16, 32, 128, 256, 512] {
            for scale in [1, 2] {
                let side = points * scale
                let rep = NSBitmapImageRep(
                    bitmapDataPlanes: nil, pixelsWide: side, pixelsHigh: side, bitsPerSample: 8, samplesPerPixel: 4,
                    hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
                icon(
                    in: CGRect(x: 0, y: 0, width: side, height: side), NSGraphicsContext(bitmapImageRep: rep)!.cgContext
                )
                try rep.representation(using: .png, properties: [:])!
                    .write(to: folder.appendingPathComponent("icon_\(points)x\(points)\(scale == 2 ? "@2x" : "").png"))
            }
        }
    }
}
