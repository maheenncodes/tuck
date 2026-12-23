import AppKit
import SwiftUI

/// A floating card. It takes the keyboard without making this app the active one, so the app the
/// user was in stays in front and gets the paste.
final class CardPanel: NSPanel {
    /// Sees every key before the focused control does. True means it was used.
    var onKey: ((NSEvent) -> Bool)?
    var onLoseFocus: (() -> Void)?
    private let takesKeys: Bool

    init<V: View>(takesKeys: Bool = true, resized: @escaping (CGSize) -> Void, @ViewBuilder content: () -> V) {
        self.takesKeys = takesKeys
        super.init(
            contentRect: .init(x: 0, y: 0, width: 10, height: 10), styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered, defer: true)
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .popUpMenu
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        isRestorable = false  // Window restoration would write a picture of the contents to disk.
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
        let host = NSHostingView(
            rootView: content().fixedSize().onGeometryChange(for: CGSize.self, of: \.size, action: resized))
        host.sizingOptions = [.intrinsicContentSize]
        host.safeAreaRegions = []
        contentView = host
    }

    var contentSize: CGSize { contentView?.fittingSize ?? .zero }
    override var canBecomeKey: Bool { takesKeys }
    override var canBecomeMain: Bool { false }

    /// While an input method is composing, keys such as Enter belong to it.
    private var isComposing: Bool { (firstResponder as? NSTextView)?.hasMarkedText() == true }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .keyDown, !isComposing, onKey?(event) == true { return }
        super.sendEvent(event)
    }
    override func performKeyEquivalent(with event: NSEvent) -> Bool {
        if event.type == .keyDown, !isComposing, onKey?(event) == true { return true }
        return super.performKeyEquivalent(with: event)
    }
    override func resignKey() {
        super.resignKey()
        onLoseFocus?()
    }
}

/// Settings and first launch: ordinary windows with a title bar.
func makeWindow<V: View>(title: String, showsTitle: Bool, @ViewBuilder content: () -> V) -> NSWindow {
    let window = NSWindow(
        contentRect: .init(x: 0, y: 0, width: 600, height: 500),
        styleMask: showsTitle ? [.titled, .closable] : [.titled, .closable, .fullSizeContentView],
        backing: .buffered, defer: false)
    window.title = title
    window.titleVisibility = showsTitle ? .visible : .hidden
    window.titlebarAppearsTransparent = !showsTitle
    window.isReleasedWhenClosed = false
    window.isRestorable = false
    // Opens on the desktop the user is on, instead of taking them to another one.
    window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    // The window follows the height of what is in it.
    let host = NSHostingController(rootView: content())
    host.sizingOptions = [.preferredContentSize]
    host.safeAreaRegions = []  // Otherwise the hidden title bar's height is added as an empty strip at the bottom.
    window.contentViewController = host
    window.center()
    return window
}
