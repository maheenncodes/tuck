import AppKit
import ApplicationServices

/// The macOS permission that lets Tuck press ⌘V and find the text cursor.
public enum PastePermission {
    public static var isGiven: Bool { AXIsProcessTrusted() }

    /// Shows the macOS message, which has its own button to System Settings.
    public static func ask() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    public static func openSystemSettings() {
        NSWorkspace.shared.open(
            URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    /// Calls back when the permission of any app changes. macOS can be a little late with the new answer,
    /// so it calls back more than once.
    public static func onChange(_ check: @escaping () -> Void) {
        DistributedNotificationCenter.default().addObserver(
            forName: .init("com.apple.accessibility.api"), object: nil, queue: .main
        ) { _ in
            for delay in [0.1, 0.5, 1.5] { DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: check) }
        }
    }
}
