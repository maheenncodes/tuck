import CoreGraphics

/// Where the dropdown goes. Screen coordinates with y pointing up, as AppKit uses.
public enum Placement {
    public static let gap: CGFloat = 8
    public static let margin: CGFloat = 8

    /// True when the panel should open above the anchor, because its tallest form does not fit below
    /// and there is more room above.
    public static func opensAbove(anchor: CGRect, tallest: CGFloat, visible: CGRect) -> Bool {
        let below = anchor.minY - visible.minY - gap - margin
        let above = visible.maxY - anchor.maxY - gap - margin
        return below < tallest && above > below
    }

    public static func frame(size: CGSize, anchor: CGRect, above: Bool, visible: CGRect) -> CGRect {
        let room = visible.insetBy(dx: margin, dy: margin)
        let w = min(size.width, room.width)
        let h = min(size.height, room.height)
        let y = above ? anchor.maxY + gap : anchor.minY - gap - h
        return CGRect(
            x: min(max(anchor.minX, room.minX), room.maxX - w),
            y: min(max(y, room.minY), room.maxY - h), width: w, height: h)
    }

    /// Apps sometimes report an empty or far-off cursor. Those are not used.
    public static func usableCaret(_ rect: CGRect?, screens: [CGRect]) -> CGRect? {
        guard let r = rect, r.height >= 4, r.height < 400, r.minX.isFinite, r.minY.isFinite,
            screens.contains(where: { $0.contains(CGPoint(x: r.minX, y: r.midY)) })
        else { return nil }
        return r
    }
}
