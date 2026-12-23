import AppKit
import SwiftUI
import TuckCore

/// The add and edit window.
extension AppController {
    /// ⌘⇧S. Apart from pasting, this is the only time the app reads the clipboard.
    func saveCopied() {
        if returnToOpenEditor() { return }
        let text = outside.pasteboard.plainText ?? ""
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return openEditor(.add) }
        openEditor(.copied, text: text, asPassword: outside.pasteboard.isMarkedSecret)
    }

    func openEditor(
        _ mode: EditorModel.Mode, text: String = "", name: String = "", asPassword: Bool = false, fromList: Bool = false
    ) {
        closeMessage()
        closeEditor()
        returnsToList = fromList
        if !fromList { findPlace() }
        closeList()
        let model = EditorModel(mode: mode, text: text, name: name, asPassword: asPassword, library: library)
        editor = model
        let panel = CardPanel(resized: { [weak self] in self?.placeEditor($0) }) {
            EditorView(
                model: model, save: { [weak self] in self?.saveEditor() },
                cancel: { [weak self] in self?.cancelEditor() },
                delete: { [weak self] in self?.deleteFromEditor() })
        }
        panel.level = .floating
        panel.isMovableByWindowBackground = true
        panel.onKey = { [weak self] in self?.editorKey($0) ?? false }
        editorPanel = panel
        placeEditor(panel.contentSize)
        panel.makeKeyAndOrderFront(nil)
    }

    func placeEditor(_ size: CGSize) {
        guard let panel = editorPanel, size.height > 1 else { return }
        let area = visibleArea
        // Centred at first. Later size changes keep the top where it is.
        let top = panel.isVisible ? panel.frame.maxY : area.midY + size.height / 2 + area.height * 0.04
        let left = panel.isVisible ? panel.frame.minX : area.midX - size.width / 2
        let corner = CGRect(x: left, y: top + Placement.gap, width: 0, height: 0)
        panel.setFrame(Placement.frame(size: size, anchor: corner, above: false, visible: area), display: true)
        panel.invalidateShadow()
    }

    func editorKey(_ event: NSEvent) -> Bool {
        guard let press = KeyPress(event) else { return false }
        switch press.key {
        case .escape:
            cancelEditor()
            return true
        case .enter:
            // In the multi-line text, Return is a new line and ⌘Return saves.
            if !press.command, let view = editorPanel?.firstResponder as? NSTextView, !view.isFieldEditor {
                return false
            }
            if !press.isRepeat { saveEditor() }
            return true
        default: return false
        }
    }

    func saveEditor() {
        guard let editor, let id = editor.save(), let name = library.items.first(where: { $0.id == id })?.name else {
            return
        }
        let place = editorPanel?.frame ?? anchor
        closeEditor()
        if returnsToList {
            openList(select: id, toast: "Saved \(name)", keepPlace: true)
        } else {
            show(
                "Saved \(name). Press \(settings.openShortcut.label) to find it.",
                near: CGRect(x: place.minX, y: place.maxY, width: 0, height: 0), for: 3)
        }
    }
    func cancelEditor() {
        let back = returnsToList
        let query = dropdown.query
        let id = dropdown.selectedID
        closeEditor()
        guard back else { return }
        openList(query: query, select: id, keepPlace: true)
    }
    func deleteFromEditor() {
        guard let item = editor?.editing else { return }
        closeEditor()
        openList(keepPlace: true)
        dropdown.delete(item)
    }
    func closeEditor() {
        editorPanel?.orderOut(nil)
        editorPanel = nil
        editor = nil
    }
}
