import AppKit
import SwiftUI
import TuckCore

/// The dropdown: opening, placing and closing it.
extension AppController {
    func toggleList() {
        // The list is about to close by itself after a save. The shortcut then means "I want to use it".
        if closesAfterSaving {
            closesAfterSaving = false
            return
        }
        if listPanel?.isVisible == true { closeList() } else if !returnToOpenEditor() { openList() }
    }

    /// An add/edit window may hold unsaved typing, so the shortcuts and menu bring it back instead of replacing it.
    func returnToOpenEditor() -> Bool {
        guard let panel = editorPanel, panel.isVisible else { return false }
        panel.makeKeyAndOrderFront(nil)
        return true
    }

    /// `query` and `select` are used when coming back from the editor. The place on screen is then kept.
    func openList(query: String = "", select id: UUID? = nil, keepPlace: Bool = false) {
        closeMessage()
        endSaved()
        if !keepPlace {
            closeEditor()
            findPlace()
        }
        if listPanel == nil {
            let panel = CardPanel(resized: { [weak self] in self?.placeList($0) }) {
                DropdownView(
                    model: dropdown, settings: settings, canPaste: outside.mayPaste,
                    turnOnPasting: { [weak self] in self?.openSettings(turnOnPasting: true) }, pointer: outside.pointer)
            }
            panel.onKey = { [weak self] event in
                // The Enter that saved may still be held down. That is not using the list.
                if !event.isARepeat { self?.closesAfterSaving = false }
                return KeyPress(event).map { self?.dropdown.handle($0) ?? false } ?? false
            }
            panel.onLoseFocus = { [weak self] in self?.closeList() }
            listPanel = panel
        }
        dropdown.opened(pointer: outside.pointer(), query: query, select: id, toast: library.loadProblem)
        let panel = listPanel as! CardPanel
        placeList(panel.contentSize)
        panel.makeKeyAndOrderFront(nil)
    }

    /// Marks the saved row for a moment. After ⌘⇧S or the menu the list then closes, unless it is being used.
    func showSaved(_ id: UUID, thenClose: Bool) {
        dropdown.savedID = id
        closesAfterSaving = thenClose
        savedTimer = Timer.scheduledTimer(withTimeInterval: 1.6, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            self.dropdown.savedID = nil
            if self.closesAfterSaving {
                // Waits while the pointer is on the list.
                if let frame = self.listPanel?.frame, frame.contains(self.outside.pointer()) { return }
                return self.closeList()
            }
            timer.invalidate()
        }
    }
    func endSaved() {
        savedTimer?.invalidate()
        savedTimer = nil
        closesAfterSaving = false
        dropdown.savedID = nil
    }

    func findPlace() {
        let front = NSWorkspace.shared.frontmostApplication
        target = front
        let point = outside.pointer()
        anchor =
            Placement.usableCaret(outside.caret(), screens: NSScreen.screens.map(\.frame))
            ?? CGRect(origin: point, size: .zero)
        opensAbove = Placement.opensAbove(anchor: anchor, tallest: DropdownView.tallest, visible: visibleArea)
    }
    var visibleArea: CGRect {
        let point = CGPoint(x: anchor.minX, y: anchor.midY)
        return
            (NSScreen.screens.first { NSMouseInRect(point, $0.frame, false) } ?? NSScreen.main ?? NSScreen.screens.first)?
            .visibleFrame
            ?? CGRect(x: 0, y: 0, width: 1280, height: 800)
    }
    func placeList(_ size: CGSize) {
        guard let panel = listPanel, size.height > 1 else { return }
        panel.setFrame(
            Placement.frame(size: size, anchor: anchor, above: opensAbove, visible: visibleArea), display: true)
        panel.invalidateShadow()
    }

    func closeList() {
        guard let panel = listPanel, panel.isVisible else { return }
        endSaved()
        panel.orderOut(nil)
        dropdown.closed()
    }
}
