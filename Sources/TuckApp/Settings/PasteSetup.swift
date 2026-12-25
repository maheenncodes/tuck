import AppKit
import TuckCore
import TuckMac

/// Turning on one-step pasting, inside Settings or the welcome screen.
final class PasteSetup: ObservableObject {
    enum Step {
        /// Explaining what it is.
        case offer
        /// The steps are on screen while the user is in System Settings.
        case waiting
        /// It stays off for now.
        case off
    }

    @Published var step: Step { didSet { if step != oldValue { showsHelp = false } } }
    @Published var showsHelp = false
    let guide: PasteGuide
    /// The window it is shown in.
    weak var window: NSWindow?

    init(_ step: Step, guide: PasteGuide = .current) {
        self.step = step
        self.guide = guide
    }

    func ask() {
        step = .waiting
        // Stays on top, on whichever desktop System Settings opens.
        window?.level = .floating
        window?.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        // Once the steps are laid out: the top right corner, clear of System Settings.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [window] in
            guard let window, let screen = (window.screen ?? .main)?.visibleFrame else { return }
            let corner = CGPoint(x: screen.maxX - window.frame.width - 16, y: screen.maxY - window.frame.height - 16)
            window.setFrame(CGRect(origin: corner, size: window.frame.size), display: true, animate: true)
        }
        PastePermission.ask()
    }

    /// Goes to a step that needs no System Settings, so the window acts like any other again.
    func leave(for step: Step) {
        self.step = step
        window?.level = .normal
        window?.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
    }

    /// Shows the good news over System Settings, without taking the keyboard.
    func permissionGiven() {
        if step == .waiting, window?.isVisible == true { window?.orderFrontRegardless() }
        leave(for: .off)
    }
}
