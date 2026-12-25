import Combine
import Foundation
import TuckMac

/// What only macOS knows: permissions, login and refused shortcuts.
final class SystemStatus: ObservableObject {
    @Published private(set) var mayPaste: Bool
    @Published private(set) var startsAtLogin: Bool
    @Published private(set) var loginProblem: String?
    @Published var shortcutProblem: String?

    private var timer: Timer?
    private var activity: NSObjectProtocol?

    /// The real answers, or made-up ones for pictures.
    init(mayPaste: Bool = PastePermission.isGiven, startsAtLogin: Bool = LoginItem.isOn) {
        self.mayPaste = mayPaste
        self.startsAtLogin = startsAtLogin
    }

    func refresh() {
        if mayPaste != PastePermission.isGiven { mayPaste.toggle() }
        if startsAtLogin != LoginItem.isOn { startsAtLogin.toggle() }
    }

    func flipLogin() {
        loginProblem = nil
        do { try LoginItem.set(!LoginItem.isOn) } catch {
            loginProblem = "macOS did not allow that: \(error.localizedDescription)"
        }
        refresh()
    }

    /// Keeps looking for a changed permission while a window that shows it is open.
    func keepRefreshing(while isNeeded: @escaping () -> Bool) {
        refresh()
        guard timer == nil else { return }
        // Otherwise macOS slows the timer down while System Settings is in front.
        activity = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Waiting for a permission change")
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            if isNeeded() { self?.refresh() } else { self?.stopRefreshing() }
        }
    }
    private func stopRefreshing() {
        timer?.invalidate()
        timer = nil
        if let activity { ProcessInfo.processInfo.endActivity(activity) }
        activity = nil
    }
}
