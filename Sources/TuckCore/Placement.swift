import CoreGraphics

/// Where a panel goes on screen. Heights go up from the bottom, as they do in AppKit.
public enum Placement {
    public static let gap: CGFloat = 8
    private static let margin: CGFloat = 8

    /// Above only when the tallest form of the panel does not fit below and there is more room above.
    public static func opensAbove(_ anchor: CGRect, tallest: CGFloat, on screen: CGRect) -> Bool {
        let below = anchor.minY - screen.minY - gap - margin
        let above = screen.maxY - anchor.maxY - gap - margin
        return below < tallest && above > below
    }

    /// Next to the anchor, moved as far as needed to be fully on screen.
    public static func frame(_ size: CGSize, nextTo anchor: CGRect, above: Bool, on screen: CGRect) -> CGRect {
        let room = screen.insetBy(dx: margin, dy: margin)
        let width = min(size.width, room.width)
        let height = min(size.height, room.height)
        let y = above ? anchor.maxY + gap : anchor.minY - gap - height
        return CGRect(
            x: min(max(anchor.minX, room.minX), room.maxX - width),
            y: min(max(y, room.minY), room.maxY - height), width: width, height: height)
    }

    /// Apps sometimes report an empty or far-off text cursor. Those are ignored.
    public static func usable(_ cursor: CGRect?, screens: [CGRect]) -> CGRect? {
        guard let cursor, (4..<400).contains(cursor.height), cursor.minX.isFinite, cursor.minY.isFinite else {
            return nil
        }
        let middle = CGPoint(x: cursor.minX, y: cursor.midY)
        return screens.contains { $0.contains(middle) } ? cursor : nil
    }
}
