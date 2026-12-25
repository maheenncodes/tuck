import AppKit
import Combine
import SwiftUI
import TuckCore

/// Joins the rules, the windows and macOS.
public final class AppController: NSObject, NSApplicationDelegate, NSWindowDelegate, NSMenuDelegate {
    let outside: Outside
    let settings: AppSettings
    let library: StringLibrary
    let dropdown: DropdownModel
    let status = AppStatus()
    let welcome = PasteSetup(.choose)
    let pasteSetup = PasteSetup(.copy)
    var editor: EditorModel?
    let paster: Paster

    var statusItem: NSStatusItem?
    var shortcuts: GlobalShortcuts?
    /// Runs only while Settings or first launch is open, to notice a permission change. It never touches the clipboard.
    var statusTimer: Timer?
    /// Held while that timer runs. Otherwise macOS slows it down when System Settings is in front.
    var staysAwake: NSObjectProtocol?
    var watching: Set<AnyCancellable> = []

    var listPanel: NSPanel?
    var editorPanel: NSPanel?
    var messagePanel: NSPanel?
    var settingsWindow: NSWindow?
    var welcomeWindow: NSWindow?

    /// The app that gets the paste.
    var target: NSRunningApplication?
    var anchor = CGRect.zero
    var opensAbove = false
    /// The editor was opened from the list, so it goes back there.
    var returnsToList = false
    var messageTimer: Timer?
    var savedTimer: Timer?
    /// The list was opened only to show what was saved.
    var closesAfterSaving = false

    public init(outside: Outside) {
        self.outside = outside
        settings = AppSettings(defaults: outside.defaults)
        library = StringLibrary(directory: outside.directory, secrets: outside.secrets)
        dropdown = DropdownModel(library: library)
        paster = Paster(pasteboard: outside.pasteboard, pressPaste: outside.pressPaste)
        super.init()
        dropdown.onChoose = { [weak self] in self?.choose($0) }
        dropdown.onAdd = { [weak self] in self?.openEditor(.add, name: $0, fromList: true) }
        dropdown.onEdit = { [weak self] in self?.openEditor(.edit($0), fromList: true) }
        dropdown.onClose = { [weak self] in self?.closeList() }
    }

    // MARK: Starting and stopping

    public func applicationDidFinishLaunching(_ note: Notification) {
        NSApp.mainMenu = Self.mainMenu()
        makeStatusItem()
        refreshStatus()
        shortcuts = GlobalShortcuts()
        registerShortcuts(open: settings.openShortcut, save: settings.saveShortcut)
        settings.$openShortcut.combineLatest(settings.$saveShortcut).dropFirst()
            .sink { [weak self] in self?.registerShortcuts(open: $0, save: $1) }.store(in: &watching)
        // macOS sends this when any app's Accessibility switch changes. The answer can lag behind it a little.
        DistributedNotificationCenter.default().addObserver(
            forName: .init("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            for delay in [0.1, 0.5, 1.5] {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { self?.refreshStatus() }
            }
        }
        if !settings.welcomed { openWelcome() }
    }
    public func applicationDidBecomeActive(_ note: Notification) { refreshStatus() }

    public func applicationWillTerminate(_ note: Notification) {
        paster.flush()
        library.finishDeletes()
    }
    public func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows: Bool) -> Bool {
        if !hasVisibleWindows { settings.welcomed ? openList() : openWelcome() }
        return false
    }

    func watchStatus() {
        refreshStatus()
        guard statusTimer == nil else { return }
        staysAwake = ProcessInfo.processInfo.beginActivity(
            options: .userInitiatedAllowingIdleSystemSleep, reason: "Waiting for a permission change")
        statusTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] timer in
            guard let self, self.settingsWindow?.isVisible == true || self.welcomeWindow?.isVisible == true else {
                timer.invalidate()
                self?.statusTimer = nil
                if let awake = self?.staysAwake { ProcessInfo.processInfo.endActivity(awake) }
                self?.staysAwake = nil
                return
            }
            self.refreshStatus()
        }
    }
    func refreshStatus() {
        let may = outside.mayPaste()
        let login = outside.startsAtLogin()
        if status.mayPaste != may {
            status.mayPaste = may
            // Shows the good news over System Settings, without taking the keyboard.
            if may {
                for (setup, window) in [(welcome, welcomeWindow), (pasteSetup, settingsWindow)]
                where setup.step == .waiting && window?.isVisible == true {
                    window?.orderFrontRegardless()
                    window?.level = .normal
                }
                pasteSetup.step = .copy
            }
        }
        if status.startsAtLogin != login { status.startsAtLogin = login }
    }
    func registerShortcuts(open: Shortcut, save: Shortcut) {
        guard let shortcuts else { return }
        var refused: [String] = []
        if !shortcuts.set(1, open, { [weak self] in self?.toggleList() }) { refused.append(open.label) }
        if !shortcuts.set(2, save, { [weak self] in self?.saveCopied() }) { refused.append(save.label) }
        status.shortcutProblem =
            refused.isEmpty ? nil : "macOS would not allow \(refused.joined(separator: " or ")). Pick another."
    }

    /// Never shown, because the app has no Dock icon. It makes ⌘C, ⌘V and ⌘Z work in text fields.
    static func mainMenu() -> NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        edit.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let menu = NSMenu()
        for sub in [NSMenu(title: "App"), edit] {
            let item = NSMenuItem()
            item.submenu = sub
            menu.addItem(item)
        }
        return menu
    }
}
