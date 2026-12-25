import AppKit
import TuckCore
import TuckMac

/// Opens, places and closes the list.
final class ListController {
    /// How long a row says "Saved".
    private static let savedTime: TimeInterval = 1.6
    /// How long a row says "Copied". Short, because the user is about to press ⌘V.
    private static let copiedTime: TimeInterval = 0.6

    let model: ListModel
    /// Where the user was when the list opened.
    private(set) var start = StartingPoint.now()
    private let settings: AppSettings
    private let status: SystemStatus
    private let turnOnPasting: () -> Void
    private var markTimer: Timer?
    /// The list is only showing "Copied". The keyboard is already back in the user's app.
    private var isLeaving = false
    private var panel: CardPanel?

    init(
        library: Library, settings: AppSettings, status: SystemStatus, turnOnPasting: @escaping () -> Void
    ) {
        model = ListModel(library: library)
        self.settings = settings
        self.status = status
        self.turnOnPasting = turnOnPasting
    }

    var isOpen: Bool { panel?.isVisible == true }
    var frame: CGRect { panel?.frame ?? .zero }

    func open(from start: StartingPoint, query: String = "", highlight id: UUID? = nil) {
        self.start = start
        isLeaving = false
        markTimer?.invalidate()
        status.refresh()
        model.opened(pointer: NSEvent.mouseLocation, query: query, highlight: id)
        let panel = panel ?? makePanel()
        self.panel = panel
        place(panel.contentSize)
        panel.makeKeyAndOrderFront(nil)
    }

    func close() {
        guard isOpen else { return }
        isLeaving = false
        markTimer?.invalidate()
        panel?.orderOut(nil)
        model.closed()
    }

    /// Opens with the new item marked as saved. With `thenClose`, it closes again unless it is being used.
    func openAfterSaving(_ item: SavedItem, from start: StartingPoint, thenClose: Bool) {
        open(from: start, highlight: item.id)
        model.markSaved(item.id, thenClose: thenClose)
        if let panel { announce("Saved \(item.name)", from: panel) }
        markTimer = Timer.scheduledTimer(withTimeInterval: Self.savedTime, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            switch model.savedMarkEnded(pointerIsOnList: frame.contains(NSEvent.mouseLocation)) {
            case .closeList: close()
            case .keepWaiting: break
            case .nothing: timer.invalidate()
            }
        }
    }

    /// Says "Copied" on the row, then closes. Returns false if the list is no longer open to say it.
    func closeAfterCopying(_ item: SavedItem) -> Bool {
        guard isOpen, let panel else { return false }
        markTimer?.invalidate()
        model.markCopied(item.id)
        announce("Copied \(item.name)", from: panel)
        // Gives the keyboard back now, so that ⌘V works even before the list has closed.
        isLeaving = true
        panel.orderOut(nil)
        panel.orderFrontRegardless()
        markTimer = Timer.scheduledTimer(withTimeInterval: Self.copiedTime, repeats: false) { [weak self] _ in
            self?.close()
        }
        return true
    }

    private func makePanel() -> CardPanel {
        let panel = CardPanel(onResize: { [weak self] in self?.place($0) }) {
            ListView(model: model, settings: settings, status: status, turnOnPasting: turnOnPasting)
        }
        panel.onKey = { [weak self] event in KeyPress(event).map { self?.model.handle($0) == true } ?? false }
        panel.onLoseFocus = { [weak self] in if self?.isLeaving == false { self?.close() } }
        return panel
    }

    private func place(_ size: CGSize) {
        if size.height > 1 { panel?.place(at: start.frame(for: size)) }
    }
}
