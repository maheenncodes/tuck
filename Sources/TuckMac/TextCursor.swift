import AppKit
import ApplicationServices

public enum TextCursor {
    /// Where the text cursor is on screen, if the app in front says so. Needs the permission for pasting.
    public static func locate() -> CGRect? {
        guard PastePermission.isGiven, let mainScreen = NSScreen.screens.first else { return nil }
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.2)  // A busy app must not hold up the list.
        guard let focused = value(kAXFocusedUIElementAttribute, of: system),
            CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return nil }
        let field = focused as! AXUIElement
        AXUIElementSetMessagingTimeout(field, 0.2)

        var bounds: CFTypeRef?
        guard let selection = value(kAXSelectedTextRangeAttribute, of: field),
            AXUIElementCopyParameterizedAttributeValue(
                field, kAXBoundsForRangeParameterizedAttribute as CFString, selection, &bounds) == .success,
            let bounds, CFGetTypeID(bounds) == AXValueGetTypeID()
        else { return nil }
        var cursor = CGRect.zero
        guard AXValueGetValue(bounds as! AXValue, .cgRect, &cursor) else { return nil }
        // Accessibility measures down from the top of the main screen, AppKit up from its bottom.
        cursor.origin.y = mainScreen.frame.maxY - cursor.maxY
        return cursor
    }

    private static func value(_ attribute: String, of element: AXUIElement) -> CFTypeRef? {
        var value: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success ? value : nil
    }
}
