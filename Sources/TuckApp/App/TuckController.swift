import AppKit
import Combine
import TuckCore
import TuckMac

/// Connects the journeys: opening the list, saving, pasting and Settings.
public final class TuckController: NSObject, NSApplicationDelegate {
    private let settings = AppSettings(defaults: .standard)
    private let library: Library = {
        let folder = URL.applicationSupportDirectory.appendingPathComponent("Tuck")
        return Library(folder: folder, secrets: Vault.isAvailable ? Vault(folder: folder) : Keychain())
    }()
    private let status = SystemStatus()
    private let shortcuts = GlobalShortcuts()
    private lazy var lock = PasswordLock(settings: settings, ask: TouchID.ask)

    private lazy var list = ListController(library: library, settings: settings, status: status) { [weak self] in
        self?.openSettings(turnOnPasting: true)
    }
    private lazy var editor = EditorController(library: library, lock: lock)
    private lazy var paste = PasteController(library: library, lock: lock)
    private lazy var settingsWindow = SettingsController(settings: settings, status: status, lock: lock) {
        [weak self] isRecording in
        // A shortcut must not run while the user presses it to choose it.
        if isRecording { self?.shortcuts.removeAll() } else { self?.registerShortcuts() }
    }
    private lazy var welcome = WelcomeController(settings: settings, status: status) { [weak self] in
        self?.addItem()
    }
    private var menu: StatusMenu?
    private var changes: Set<AnyCancellable> = []

    // MARK: Starting and stopping

    public func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.mainMenu = .editing
        menu = StatusMenu(willOpen: { [weak self] in self?.list.close() }) { [weak self] in self?.menuGroups ?? [] }
        list.model.onAction = { [weak self] in self?.handle($0) }

        registerShortcuts()
        settings.$openShortcut.combineLatest(settings.$saveShortcut).dropFirst()
            .receive(on: DispatchQueue.main)  // The new shortcut is stored just after it is announced.
            .sink { [weak self] _ in self?.registerShortcuts() }.store(in: &changes)

        PastePermission.onChange { [weak self] in self?.status.refresh() }
        status.$mayPaste.dropFirst().removeDuplicates().filter { $0 }
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.settingsWindow.permissionGiven()
                self?.welcome.permissionGiven()
            }.store(in: &changes)

        if !settings.welcomed { openWelcome() }
    }

    public func applicationDidBecomeActive(_ notification: Notification) { status.refresh() }

    /// Opening Tuck again, for example from Applications.
    public func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { settings.welcomed ? toggleList() : openWelcome() }
        return false
    }

    public func applicationWillTerminate(_ notification: Notification) {
        paste.finish()
        library.finishDeletes()
    }

    private func registerShortcuts() {
        shortcuts.removeAll()
        var refused: [String] = []
        if !shortcuts.add(settings.openShortcut, action: { [weak self] in self?.toggleList() }) {
            refused.append(settings.openShortcut.label)
        }
        if !shortcuts.add(settings.saveShortcut, action: { [weak self] in self?.saveCopied() }) {
            refused.append(settings.saveShortcut.label)
        }
        status.shortcutProblem =
            refused.isEmpty ? nil : "macOS would not allow \(refused.joined(separator: " or ")). Pick another."
    }

    private var menuGroups: [[StatusMenu.Entry]] {
        [
            [
                .init(title: "Open Tuck", shortcut: settings.openShortcut) { [weak self] in self?.toggleList() },
                .init(title: "Save What I Copied", shortcut: settings.saveShortcut) { [weak self] in self?.saveCopied()
                },
                .init(title: "Add an Item…") { [weak self] in self?.addItem() },
            ],
            [
                .init(title: "Settings…") { [weak self] in self?.openSettings() },
                .init(title: "Welcome to Tuck") { [weak self] in self?.openWelcome() },
                .init(title: "Quit Tuck") { NSApp.terminate(nil) },
            ],
        ]
    }

    // MARK: The list

    private func toggleList() {
        // After a save the list is about to close by itself. The shortcut then means "keep it open".
        if list.isOpen {
            if !list.model.keepOpen() { list.close() }
        } else if !editor.bringBack() {
            paste.closeMessage()
            list.open(from: .now())
        }
    }

    private func handle(_ action: ListModel.Action) {
        switch action {
        case .close: list.close()
        case .choose(let item): choose(item)
        case .add(let name): edit(.add, name: name)
        case .edit(let item): edit(.edit(item))
        }
    }

    private func choose(_ item: SavedItem) {
        if PastePermission.isGiven {
            paste.paste(item, from: list) { [weak self] in self?.menu?.showTick() }
        } else {
            paste.copy(item, from: list) { [weak self] in
                // Touch ID can take the keyboard, which closes the list.
                if self?.list.closeAfterCopying(item) == false { self?.menu?.showTick() }
            }
        }
    }

    /// Adding or editing from the list, which comes back afterwards as it was.
    private func edit(_ mode: EditorModel.Mode, name: String = "") {
        let start = list.start
        let query = list.model.query
        let highlighted = list.model.highlightedID
        list.close()
        editor.open(mode, name: name, from: start) { [weak self] result in
            guard let self else { return }
            switch result {
            case .saved(let item): list.openAfterSaving(item, from: start, thenClose: false)
            case .cancelled: list.open(from: start, query: query, highlight: highlighted)
            case .delete(let item):
                list.open(from: start)
                list.model.delete(item)
            }
        }
    }

    // MARK: Saving from anywhere

    /// ⌘⇧S. Apart from pasting, this is the only time Tuck reads the clipboard.
    private func saveCopied() {
        let clipboard = NSPasteboard.general
        let text = clipboard.plainText ?? ""
        let isBlank = text.allSatisfy(\.isWhitespace)
        openEditor(isBlank ? .add : .copied, text: isBlank ? "" : text, isPassword: clipboard.isMarkedAsPassword)
    }
    private func addItem() { openEditor(.add) }

    private func openEditor(_ mode: EditorModel.Mode, text: String = "", isPassword: Bool = false) {
        guard !editor.bringBack() else { return }
        paste.closeMessage()
        list.close()
        let start = StartingPoint.now()
        editor.open(mode, text: text, isPassword: isPassword, from: start) { [weak self] result in
            if case .saved(let item) = result { self?.list.openAfterSaving(item, from: start, thenClose: true) }
        }
    }

    // MARK: Windows

    private func openSettings(turnOnPasting: Bool = false) {
        list.close()
        settingsWindow.open(turnOnPasting: turnOnPasting)
    }
    private func openWelcome() { welcome.open(hasItems: !library.items.isEmpty) }
}
