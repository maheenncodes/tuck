import AppKit
import SwiftUI
import TuckCore

/// The menu bar icon and its menu.
extension AppController {
    /// An ordinary Mac menu, so it looks and behaves like every other one in the menu bar.
    func makeStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = Logo.menuBar
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }
    /// Rebuilt each time it opens, so it shows the current shortcuts.
    public func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector, _ shortcut: Shortcut? = nil) {
            let item = menu.addItem(withTitle: title, action: action, keyEquivalent: shortcut?.key.lowercased() ?? "")
            item.target = self
            if let m = shortcut?.modifiers {
                var flags: NSEvent.ModifierFlags = []
                if m.contains(.control) { flags.insert(.control) }
                if m.contains(.option) { flags.insert(.option) }
                if m.contains(.command) { flags.insert(.command) }
                if m.contains(.shift) { flags.insert(.shift) }
                item.keyEquivalentModifierMask = flags
            }
        }
        add("Open My Strings", #selector(menuOpenList), settings.openShortcut)
        add("Add a String…", #selector(menuAdd))
        menu.addItem(.separator())
        add("Settings…", #selector(menuSettings))
        add("Welcome to Tuck", #selector(menuWelcome))
        add("Quit Tuck", #selector(menuQuit))
    }
    public func menuWillOpen(_ menu: NSMenu) { closeList() }
    @objc func menuOpenList() { toggleList() }
    @objc func menuAdd() { if !returnToOpenEditor() { openEditor(.add) } }
    @objc func menuSettings() { openSettings() }
    @objc func menuWelcome() { openWelcome() }
    @objc func menuQuit() { NSApp.terminate(nil) }
}
