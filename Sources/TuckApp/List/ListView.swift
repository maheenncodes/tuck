import SwiftUI
import TuckCore

struct ListView: View {
    /// The tallest it can get, for deciding whether it opens above or below the cursor.
    static let tallest: CGFloat = 500

    @ObservedObject var model: ListModel
    @ObservedObject var settings: AppSettings
    @ObservedObject var status: SystemStatus
    let turnOnPasting: () -> Void
    @FocusState private var isSearching: Bool

    var body: some View {
        let results = model.results
        VStack(spacing: 0) {
            searchField
            Divider()
            if !results.isEmpty { ListRows(model: model, items: results) }
            if model.isEmpty { firstItem }
            if model.foundNothing { nothingFound }
            if let notice = model.notice { noticeBar(notice) }
            if !status.mayPaste, !settings.hidesPasteHint, !results.isEmpty { pasteHint }
            Divider()
            keys(hasResults: !results.isEmpty)
        }
        .font(.main).frame(width: 360).card()
        .onAppear { isSearching = true }
        .onChange(of: model.focusCount) { isSearching = true }
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
            TextField("Search your saved items", text: $model.query, prompt: Text("Search"))
                .textFieldStyle(.plain).autocorrectionDisabled().font(.system(size: 14)).focused($isSearching)
            IconButton(symbol: "plus", label: "Add an item") { model.onAction(.add(name: "")) }
                .foregroundStyle(.secondary)
        }
        .padding(.leading, 13).padding(.trailing, 8).frame(height: 38)
    }

    // MARK: When there is nothing to list

    private var firstItem: some View {
        invitation(
            "Save your first item",
            "Copy some text with ⌘C, press \(settings.saveShortcut.label) and give it a name. It will be waiting here.",
            button: "Add an item", name: "")
    }
    private var nothingFound: some View {
        invitation(
            "Nothing matches that", "Private items are found by name only.",
            button: "Save “\(model.trimmedQuery)” as a new item", name: model.trimmedQuery)
    }
    private func invitation(_ title: String, _ text: String, button: String, name: String) -> some View {
        VStack(spacing: 4) {
            Text(title).fontWeight(.semibold)
            Text(text).explanation().font(.small).multilineTextAlignment(.center)
            Button {
                model.onAction(.add(name: name))
            } label: {
                Text(button).lineLimit(1).truncationMode(.middle)
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity).padding(.horizontal, 32).padding(.vertical, 22)
    }

    // MARK: The lines at the bottom

    private func noticeBar(_ notice: ListModel.Notice) -> some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                Text(notice.text).lineLimit(1).truncationMode(.middle)
                Spacer(minLength: 0)
                if notice.undo != nil { Button("Undo") { model.undo() }.controlSize(.small).help("Undo  ⌘Z") }
            }
            .padding(.leading, 13).padding(.trailing, 8).frame(height: 34)
        }
    }

    private var pasteHint: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 8) {
                Text("Skip the extra ⌘V?").lineLimit(1)
                Spacer(minLength: 0)
                Button("Turn on one-step pasting…", action: turnOnPasting).controlSize(.small)
                IconButton(symbol: "xmark", label: "Hide this") { settings.hidesPasteHint = true }
                    .foregroundStyle(.secondary)
            }
            .padding(.leading, 13).padding(.trailing, 6).frame(height: 34)
        }
    }

    private func keys(hasResults: Bool) -> some View {
        HStack(spacing: 14) {
            key("↵", !hasResults ? "Add" : status.mayPaste ? "Paste" : "Copy, then ⌘V")
            key("↑↓", "Select")
            key("esc", "Close")
            Spacer(minLength: 0)
            if hasResults { key("⌘E", "Edit") }
        }
        .font(.small).foregroundStyle(.secondary).padding(.horizontal, 13).frame(height: 27)
    }
    private func key(_ key: String, _ label: String) -> some View {
        (Text(key).fontWeight(.medium) + Text(" " + label)).fixedSize()
    }
}
