import AppKit
import TuckCore
import TuckMac

/// Where the user was when they called Tuck: the app that gets the paste, and the place on screen.
struct StartingPoint {
    let app: NSRunningApplication?
    /// The text cursor, or the pointer when the cursor cannot be found.
    private let anchor: CGRect
    private let opensAbove: Bool
    let screen: CGRect

    static func now() -> StartingPoint {
        let screens = NSScreen.screens
        let anchor =
            Placement.usable(TextCursor.locate(), screens: screens.map(\.frame))
            ?? CGRect(origin: NSEvent.mouseLocation, size: .zero)
        let middle = CGPoint(x: anchor.minX, y: anchor.midY)
        let current = screens.first { NSMouseInRect(middle, $0.frame, false) } ?? NSScreen.main ?? screens.first
        let screen = current?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1280, height: 800)
        return StartingPoint(
            app: NSWorkspace.shared.frontmostApplication, anchor: anchor,
            opensAbove: Placement.opensAbove(anchor, tallest: ListView.tallest, on: screen), screen: screen)
    }

    /// For the list: next to the cursor.
    func frame(for size: CGSize) -> CGRect {
        Placement.frame(size, nextTo: anchor, above: opensAbove, on: screen)
    }

    /// For a message: in the corner where the list was.
    func frame(for size: CGSize, inPlaceOf list: CGRect) -> CGRect {
        let edge = opensAbove ? list.minY - Placement.gap : list.maxY + Placement.gap
        let corner = CGRect(x: list.minX, y: edge, width: 0, height: 0)
        return Placement.frame(size, nextTo: corner, above: opensAbove, on: screen)
    }
}
