import AppKit
import TuckCore
import TuckMac

/// What happens after an item is chosen: it is pasted, or copied when pasting is not possible.
final class PasteController {
    private let library: Library
    private let lock: PasswordLock
    private let paster = Paster()
    private var message: CardPanel?
    private var messageTimer: Timer?

    init(library: Library, lock: PasswordLock) {
        self.library = library
        self.lock = lock
    }

    /// Closes the list and pastes. The user sees the text appear, so only `ifCopied` needs to say something.
    func paste(_ item: SavedItem, from list: ListController, ifCopied: @escaping () -> Void) {
        let app = list.start.app?.processIdentifier
        list.close()
        read(item, from: list) { [weak self] text in
            guard let self else { return }
            func copy() {
                self.paster.copy(text, isPassword: item.type == .password)
                ifCopied()
            }
            guard PasteRules.reachesAnotherApp(app, tuck: getpid()) else { return copy() }
            waitUntilInFront(app, giveUpAt: Date() + 1) { isInFront in
                // The user has moved to another app. Pasting there would be a surprise.
                guard isInFront else { return copy() }
                self.paster.paste(text, isPassword: item.type == .password)
            }
        }
    }

    /// Copies, for the user's own ⌘V. The list stays open.
    func copy(_ item: SavedItem, from list: ListController, then done: @escaping () -> Void) {
        read(item, from: list) { [paster] text in
            paster.copy(text, isPassword: item.type == .password)
            done()
        }
    }

    /// Gets the text, after Touch ID if that is needed. A problem is shown where the list was.
    private func read(_ item: SavedItem, from list: ListController, then use: @escaping (String) -> Void) {
        let frame = list.frame
        func explain(_ problem: String) {
            list.close()
            showMessage(problem) { list.start.frame(for: $0, inPlaceOf: frame) }
        }
        lock.unlock(item, to: "use a private item") { [library] isAllowed in
            guard isAllowed else { return explain("Tuck could not check that it’s you.") }
            do { use(try library.text(of: item)) } catch { explain(error.localizedDescription) }
        }
    }

    func closeMessage() {
        messageTimer?.invalidate()
        message?.orderOut(nil)
        message = nil
    }

    /// Before quitting.
    func finish() { paster.finish() }

    /// The keyboard needs a moment to return to the user's app after the list closes.
    private func waitUntilInFront(_ app: pid_t?, giveUpAt end: Date, then: @escaping (Bool) -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) { [weak self] in
            if NSWorkspace.shared.frontmostApplication?.processIdentifier == app { return then(true) }
            if Date() > end { return then(false) }
            self?.waitUntilInFront(app, giveUpAt: end, then: then)
        }
    }

    private func showMessage(_ text: String, frame: (CGSize) -> CGRect) {
        closeMessage()
        let panel = CardPanel(takesKeyboard: false) { MessageView(text: text) }
        panel.place(at: frame(panel.contentSize))
        panel.orderFrontRegardless()
        announce(text, from: panel)
        message = panel
        messageTimer = Timer.scheduledTimer(withTimeInterval: 4, repeats: false) { [weak self] _ in
            self?.closeMessage()
        }
    }
}
