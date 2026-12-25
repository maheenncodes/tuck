import AppKit
import LocalAuthentication

public enum TouchID {
    /// Falls back to the Mac password when Touch ID is not available.
    public static func ask(_ reason: String, _ answer: @escaping (Bool) -> Void) {
        let context = LAContext()
        let window = NSApp.keyWindow
        let wasActive = NSApp.isActive
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { isUser, _ in
            DispatchQueue.main.async {
                answer(isUser)
                giveKeyboardBack(to: window, activate: wasActive)
                context.invalidate()  // Also keeps it alive until now. Without it, macOS would stop asking.
            }
        }
    }

    /// The Touch ID box takes the keyboard. macOS does not return it, and draws switches grey without it.
    private static func giveKeyboardBack(to window: NSWindow?, activate: Bool) {
        guard let window, window.isVisible else { return }
        if activate { NSApp.activate(ignoringOtherApps: true) }
        window.makeKey()
    }
}
