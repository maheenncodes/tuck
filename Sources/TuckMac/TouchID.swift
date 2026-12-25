import Foundation
import LocalAuthentication

public enum TouchID {
    /// Falls back to the Mac password when Touch ID is not available.
    public static func ask(_ reason: String, _ answer: @escaping (Bool) -> Void) {
        let context = LAContext()
        context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason) { isUser, _ in
            DispatchQueue.main.async {
                answer(isUser)
                context.invalidate()  // Also keeps it alive until now. Without it, macOS would stop asking.
            }
        }
    }
}
