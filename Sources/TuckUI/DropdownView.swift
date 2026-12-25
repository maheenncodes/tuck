import AppKit
import SwiftUI
import TuckCore

struct DropdownView: View {
    static let width: CGFloat = 360
    static let listHeight: CGFloat = 344
    /// The tallest it can get, used to decide whether to open above or below the cursor.
    static let tallest: CGFloat = 500

    @ObservedObject var model: DropdownModel
    @ObservedObject var settings: AppSettings
    let canPaste: () -> Bool
    let turnOnPasting: () -> Void
    let pointer: () -> CGPoint
    @FocusState private var searching: Bool

    var body: some View {
        let rows = model.rows
        let selected = model.selected?.id
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
                TextField("Search your strings", text: $model.query, prompt: Text("Search"))
                    .textFieldStyle(.plain).autocorrectionDisabled().font(.system(size: 14)).focused($searching)
                IconButton(symbol: "plus", label: "Add a string") { model.onAdd("") }.foregroundStyle(.secondary)
            }
            .padding(.leading, 13).padding(.trailing, 8).frame(height: 38)
            Divider()
            if !rows.isEmpty { list(rows, selected) }
            if model.isFirstUse {
                empty(
                    "Save your first string",
                    "Copy something you use a lot, press \(settings.saveShortcut.label) and name it. It will be waiting here.",
                    "Add a string"
                ) { model.onAdd("") }
            }
            if model.showsNoMatch {
                empty(
                    "Nothing matches that", "Passwords are found by name only.",
                    "Save “\(model.trimmedQuery)” as a new string"
                ) { model.onAdd(model.trimmedQuery) }
            }
            if let toast = model.toast { toastBar(toast) }
            if !canPaste(), !settings.hidesPasteHint, !rows.isEmpty { pasteHint }
            Divider()
            HStack(spacing: 14) {
                key("↵", rows.isEmpty ? "Add" : canPaste() ? "Paste" : "Copy, then ⌘V")
                key("↑↓", "Select")
                key("esc", "Close")
                Spacer(minLength: 0)
                if !rows.isEmpty { key("⌘E", "Edit") }
            }
            .font(.small).foregroundStyle(.secondary).padding(.horizontal, 13).frame(height: 27)
        }
        .font(.main).frame(width: Self.width).card()
        .onAppear { searching = true }
        .onChange(of: model.focusRequests) { searching = true }
    }

    private func list(_ rows: [Row], _ selected: UUID?) -> some View {
        // Every row has one height, so the list's own height is known without measuring.
        let height = min(Self.listHeight, CGFloat(rows.count) * 42 - 2 + 10)
        return ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: 2) { ForEach(rows) { row($0, $0.id == selected) } }.padding(5)
            }
            .frame(height: height)
            // The first time the list is drawn there is no change to react to.
            .onAppear {
                if let id = model.selected?.id { DispatchQueue.main.async { scroller.scrollTo(id) } }
            }
            .onChange(of: model.revealRequests) {
                if let id = model.selected?.id { DispatchQueue.main.async { scroller.scrollTo(id) } }
            }
        }
    }

    private func row(_ row: Row, _ on: Bool) -> some View {
        let item = row.item
        return HStack(spacing: 0) {
            Button {
                model.onChoose(item)
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: item.type.symbol).font(.system(size: 13)).foregroundStyle(
                        on ? Color.onSelection : .secondary
                    )
                    .frame(width: 20).accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(item.name)
                        Text(row.preview).font(.small).foregroundStyle(
                            on ? Color.onSelection.opacity(0.85) : .secondary)
                    }
                    .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .padding(.leading, 8).frame(height: 40).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.name), \(item.type.label)")
            .accessibilityAddTraits(on ? .isSelected : [])
            if model.savedID == row.id {
                Label("Saved", systemImage: "checkmark.circle.fill").labelStyle(.titleAndIcon).font(.small)
                    .fixedSize().padding(.horizontal, 6)
            } else if on {
                IconButton(symbol: "pencil", label: "Edit", keys: "⌘E") { model.onEdit(item) }
                IconButton(symbol: "trash", label: "Delete", keys: model.query.isEmpty ? "⌘⌫" : "") {
                    model.delete(item)
                }
            }
        }
        .padding(.trailing, 6)
        .foregroundStyle(on ? Color.onSelection : .primary)
        .background(on ? Color.selection : .clear, in: RoundedRectangle(cornerRadius: 6))
        // Uses the pointer's place on the screen, so rows scrolling under a still pointer do not count as movement.
        .onContinuousHover { if case .active = $0 { model.pointerMoved(to: pointer(), over: row.id) } }
        .id(row.id)
    }

    private func empty(_ title: String, _ text: String, _ button: String, action: @escaping () -> Void) -> some View {
        VStack(spacing: 4) {
            Text(title).fontWeight(.semibold)
            Text(text).font(.small).foregroundStyle(.secondary).multilineTextAlignment(.center).fixedSize(
                horizontal: false, vertical: true)
            Button(action: action) { Text(button).lineLimit(1).truncationMode(.middle) }.padding(.top, 8)
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 32).padding(.vertical, 22)
    }

    private var pasteHint: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                Text("Skip the extra ⌘V?").lineLimit(1)
                Spacer(minLength: 0)
                Button("Turn on one-step pasting…", action: turnOnPasting).controlSize(.small)
                IconButton(symbol: "xmark", label: "Hide this") { settings.hidesPasteHint = true }.foregroundStyle(
                    .secondary)
            }
            .padding(.leading, 13).padding(.trailing, 6).frame(height: 34)
        }
    }

    private func toastBar(_ toast: Toast) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                Text(toast.text).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
                if toast.undo != nil { Button("Undo") { model.undo() }.controlSize(.small).help("Undo  ⌘Z") }
            }
            .padding(.leading, 13).padding(.trailing, 8).frame(height: 34)
        }
    }

    private func key(_ key: String, _ label: String) -> some View {
        (Text(key).fontWeight(.medium) + Text(" " + label)).fixedSize()
    }
}
