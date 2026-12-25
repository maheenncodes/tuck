import AppKit
import SwiftUI

/// A floating card. It takes the keyboard without making Tuck the active app, so the app the user
/// was in stays in front and gets the paste.
final class CardPanel: NSPanel {
    /// Sees every key before the focused field does. True means that it was used.
    var onKey: ((NSEvent) -> Bool)?
    var onLoseFocus: (() -> Void)?
    private let takesKeyboard: Bool

    init<Content: View>(
        takesKeyboard: Bool = true, onResize: @escaping (CGSize) -> Void = { _ in }, @ViewBuilder content: () -> Content
    ) {
        self.takesKeyboard = takesKeyboard
        super.init(
            contentRect: CGRect(x: 0, y: 0, width: 10, height: 10), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isRestorable = false  // Otherwise macOS would write a picture of the items to disk.
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        let host = NSHostingView(
            rootView: content().fixedSize().onGeometryChange(for: CGSize.self, of: \.size, action: onResize))
        host.sizingOptions = [.intrinsicContentSize]
        host.safeAreaRegions = []
        contentView = host
    }

    var contentSize: CGSize { contentView?.fittingSize ?? .zero }

    func place(at frame: CGRect) {
        setFrame(frame, display: true)
        invalidateShadow()
    }

    override var canBecomeKey: Bool { takesKeyboard }
    override var canBecomeMain: Bool { false }

    override func sendEvent(_ event: NSEvent) {
        if !isUsed(event) { super.sendEvent(event) }
    }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        isUsed(event) || super.performKeyEquivalent(with: event)
    }
    override func resignKey() {
        super.resignKey()
        onLoseFocus?()
    }

    private func isUsed(_ event: NSEvent) -> Bool {
        guard event.type == .keyDown else { return false }
        // While typing Japanese, for example, Enter first belongs to the word being composed.
        let isComposing = (firstResponder as? NSTextView)?.hasMarkedText() == true
        return !isComposing && onKey?(event) == true
    }
}

extension NSWindow {
    /// An ordinary window with a title bar, as tall as what is in it.
    static func titled<Content: View>(_ title: String, showsTitle: Bool, content: Content) -> NSWindow {
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 600, height: 500),
            styleMask: showsTitle ? [.titled, .closable] : [.titled, .closable, .fullSizeContentView],
            backing: .buffered, defer: false)
        window.title = title
        window.titleVisibility = showsTitle ? .visible : .hidden
        window.titlebarAppearsTransparent = !showsTitle
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        // Opens on the desktop the user is on, instead of taking them to another one.
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        let host = NSHostingController(rootView: content)
        host.sizingOptions = [.preferredContentSize]
        host.safeAreaRegions = []  // Otherwise the hidden title bar leaves an empty strip at the bottom.
        window.contentViewController = host
        window.center()
        return window
    }
}

/// Reads something out with VoiceOver.
func announce(_ text: String, from window: NSWindow) {
    NSAccessibility.post(
        element: window, notification: .announcementRequested,
        userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
}
