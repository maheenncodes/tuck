import AppKit
import TuckCore
import TuckMac

/// The menu bar icon and its menu.
final class StatusMenu: NSObject, NSMenuDelegate {
    struct Entry {
        let title: String
        var shortcut: Shortcut?
        let action: () -> Void
    }

    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let willOpen: () -> Void
    /// Asked each time the menu opens, so it shows the current shortcuts. Each group is set apart by a line.
    private let groups: () -> [[Entry]]

    init(willOpen: @escaping () -> Void, groups: @escaping () -> [[Entry]]) {
        self.willOpen = willOpen
        self.groups = groups
        super.init()
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu
        statusItem.button?.image = Logo.menuBar
    }

    /// Says that an item was copied, when no window is open to say it.
    func showTick() {
        statusItem.button?.image = NSImage(
            systemSymbolName: "checkmark.circle.fill", accessibilityDescription: "Copied")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [statusItem] in
            statusItem.button?.image = Logo.menuBar
        }
    }

    func menuWillOpen(_ menu: NSMenu) { willOpen() }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        for group in groups() {
            if !menu.items.isEmpty { menu.addItem(.separator()) }
            for entry in group {
                let item = menu.addItem(
                    withTitle: entry.title, action: #selector(run),
                    keyEquivalent: entry.shortcut?.key.lowercased() ?? "")
                item.target = self
                item.representedObject = entry.action
                if let shortcut = entry.shortcut { item.keyEquivalentModifierMask = shortcut.modifiers.appKitFlags }
            }
        }
    }
    @objc private func run(_ item: NSMenuItem) { (item.representedObject as? () -> Void)?() }
}

extension NSMenu {
    /// Never seen, because Tuck has no Dock icon. It makes ⌘C, ⌘V, ⌘Z and ⌘W work in Tuck's windows.
    static var editing: NSMenu {
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll), keyEquivalent: "a")
        edit.addItem(withTitle: "Close", action: #selector(NSWindow.performClose), keyEquivalent: "w")
        let main = NSMenu()
        // macOS treats the first menu as the app's own.
        for menu in [NSMenu(title: "Tuck"), edit] {
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        return main
    }
}
