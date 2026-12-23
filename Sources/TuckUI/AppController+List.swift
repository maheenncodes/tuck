import AppKit
import SwiftUI
import TuckCore

/// The dropdown: opening, placing and closing it.
extension AppController {
    func toggleList() {
        if listPanel?.isVisible == true { closeList() } else if !returnToOpenEditor() { openList() }
    }

    /// An add/edit window may hold unsaved typing, so the shortcuts and menu bring it back instead of replacing it.
    func returnToOpenEditor() -> Bool {
        guard let panel = editorPanel, panel.isVisible else { return false }
        panel.makeKeyAndOrderFront(nil)
        return true
    }

    /// `query`, `select` and `toast` are used when coming back from the editor. The place on screen is then kept.
    func openList(query: String = "", select id: UUID? = nil, toast: String? = nil, keepPlace: Bool = false) {
        closeMessage()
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
            panel.onKey = { [weak self] event in KeyPress(event).map { self?.dropdown.handle($0) ?? false } ?? false }
            panel.onLoseFocus = { [weak self] in self?.closeList() }
            listPanel = panel
        }
        dropdown.opened(pointer: outside.pointer(), query: query, select: id, toast: toast ?? library.loadProblem)
        let panel = listPanel as! CardPanel
        placeList(panel.contentSize)
        panel.makeKeyAndOrderFront(nil)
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
        panel.orderOut(nil)
        dropdown.closed()
    }
}
