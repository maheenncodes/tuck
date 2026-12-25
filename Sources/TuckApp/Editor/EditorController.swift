import AppKit
import TuckCore
import TuckMac

/// The add and edit window. It opens in the middle of the screen the user is on.
final class EditorController {
    enum Result {
        case saved(SavedItem)
        case cancelled
        /// The user pressed Delete while editing.
        case delete(SavedItem)
    }

    private let library: Library
    private let lock: PasswordLock
    private var panel: CardPanel?
    private var model: EditorModel?
    private var screen = CGRect.zero
    private var onFinish: (Result) -> Void = { _ in }

    init(library: Library, lock: PasswordLock) {
        self.library = library
        self.lock = lock
    }

    /// The window may hold unsaved typing, so an open one comes back instead of being replaced.
    func bringBack() -> Bool {
        guard let panel else { return false }
        panel.makeKeyAndOrderFront(nil)
        return true
    }

    func open(
        _ mode: EditorModel.Mode, text: String = "", name: String = "", isPassword: Bool = false,
        from start: StartingPoint, onFinish: @escaping (Result) -> Void
    ) {
        let model = EditorModel(
            mode, text: text, name: name, isPassword: isPassword, library: library, lock: lock)
        self.model = model
        self.onFinish = onFinish
        screen = start.screen
        let panel = CardPanel(onResize: { [weak self] in self?.place($0) }) {
            EditorView(
                model: model, save: { [weak self] in self?.save() },
                cancel: { [weak self] in self?.finish(.cancelled) },
                delete: { [weak self] in model.editing.map { self?.finish(.delete($0)) } })
        }
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.onKey = { [weak self] in self?.handle($0) == true }
        self.panel = panel
        place(panel.contentSize)
        panel.makeKeyAndOrderFront(nil)
    }

    private func save() {
        guard let id = model?.save(), let item = library.items.first(where: { $0.id == id }) else { return }
        finish(.saved(item))
    }

    private func finish(_ result: Result) {
        panel?.orderOut(nil)
        panel = nil
        model = nil
        onFinish(result)
    }

    private func handle(_ event: NSEvent) -> Bool {
        guard let press = KeyPress(event) else { return false }
        switch press.key {
        case .escape: finish(.cancelled)
        case .enter:
            // In text with several lines, Return is a new line and ⌘Return saves.
            let isInText = (panel?.firstResponder as? NSTextView)?.isFieldEditor == false
            if isInText, !press.command { return false }
            if !press.isRepeat { save() }
        default: return false
        }
        return true
    }

    private func place(_ size: CGSize) {
        guard let panel, size.height > 1 else { return }
        // Starts a little above the middle. When it grows, its top stays where it is.
        let isOpen = panel.isVisible
        let left = isOpen ? panel.frame.minX : screen.midX - size.width / 2
        let top = isOpen ? panel.frame.maxY : screen.midY + size.height / 2 + screen.height * 0.04
        let corner = CGRect(x: left, y: top + Placement.gap, width: 0, height: 0)
        panel.place(at: Placement.frame(size, nextTo: corner, above: false, on: screen))
    }
}
