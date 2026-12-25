import AppKit
import TuckCore

final class WelcomeController: NSObject, NSWindowDelegate {
    private let settings: AppSettings
    private let status: SystemStatus
    private let addFirstItem: () -> Void
    private let setup = PasteSetup(.offer)
    private var window: NSWindow?

    init(settings: AppSettings, status: SystemStatus, addFirstItem: @escaping () -> Void) {
        self.settings = settings
        self.status = status
        self.addFirstItem = addFirstItem
    }

    func open(hasItems: Bool) {
        if window?.isVisible != true { window = makeWindow(hasItems: hasItems) }
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
        status.keepRefreshing { [weak self] in self?.window?.isVisible == true }
    }

    func permissionGiven() { setup.permissionGiven() }

    /// Closing it in any way counts as having seen it.
    func windowWillClose(_ notification: Notification) { settings.welcomed = true }

    private func makeWindow(hasItems: Bool) -> NSWindow {
        setup.step = .offer
        let window = NSWindow.titled(
            "Welcome to Tuck", showsTitle: false,
            content: WelcomeView(
                setup: setup, settings: settings, status: status, hasItems: hasItems,
                close: { [weak self] in self?.window?.close() },
                addFirstItem: { [weak self] in
                    self?.window?.close()
                    self?.addFirstItem()
                }))
        window.delegate = self
        setup.window = window
        return window
    }
}
