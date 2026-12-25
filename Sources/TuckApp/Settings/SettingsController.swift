import AppKit
import TuckCore

final class SettingsController {
    private let status: SystemStatus
    private let setup = PasteSetup(.off)
    private let window: NSWindow

    init(settings: AppSettings, status: SystemStatus, lock: PasswordLock, onRecording: @escaping (Bool) -> Void) {
        self.status = status
        window = .titled(
            "Tuck Settings", showsTitle: true,
            content: SettingsView(
                settings: settings, status: status, setup: setup, lock: lock, onRecording: onRecording))
        setup.window = window
    }

    /// `turnOnPasting` goes straight to the offer, for the link in the list.
    func open(turnOnPasting: Bool) {
        if turnOnPasting || !window.isVisible { setup.leave(for: turnOnPasting ? .offer : .off) }
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        status.keepRefreshing { [window] in window.isVisible }
    }

    func permissionGiven() { setup.permissionGiven() }
}
