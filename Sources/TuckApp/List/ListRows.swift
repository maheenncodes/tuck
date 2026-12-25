import SwiftUI
import TuckCore

/// The items themselves. Every row has the same height, so the list knows its own without measuring.
struct ListRows: View {
    private static let rowHeight: CGFloat = 40
    private static let spacing: CGFloat = 2
    private static let padding: CGFloat = 5
    private static let tallest: CGFloat = 344

    @ObservedObject var model: ListModel
    let items: [SavedItem]

    var body: some View {
        let highlighted = model.highlighted?.id
        ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: Self.spacing) { ForEach(items) { row($0, isOn: $0.id == highlighted) } }
                    .padding(Self.padding)
            }
            .frame(height: min(height, Self.tallest))
            .onAppear { reveal(with: scroller) }
            .onChange(of: model.revealCount) { reveal(with: scroller) }
        }
    }

    private var height: CGFloat {
        CGFloat(items.count) * (Self.rowHeight + Self.spacing) - Self.spacing + 2 * Self.padding
    }

    private func reveal(with scroller: ScrollViewProxy) {
        guard let id = model.highlighted?.id else { return }
        DispatchQueue.main.async { scroller.scrollTo(id) }
    }

    private func row(_ item: SavedItem, isOn: Bool) -> some View {
        HStack(spacing: 0) {
            Button {
                model.onAction(.choose(item))
            } label: {
                label(item, isOn: isOn)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.name), \(item.type.label)").accessibilityAddTraits(isOn ? .isSelected : [])
            if let mark = model.mark, mark.id == item.id {
                Label(mark.text, systemImage: "checkmark.circle.fill").labelStyle(.titleAndIcon).font(.small)
                    .fixedSize().padding(.horizontal, 6)
            } else if isOn {
                IconButton(symbol: "pencil", label: "Edit", keys: "⌘E") { model.onAction(.edit(item)) }
                IconButton(symbol: "trash", label: "Delete", keys: model.query.isEmpty ? "⌘⌫" : "") {
                    model.delete(item)
                }
            }
        }
        .padding(.trailing, 6)
        .foregroundStyle(isOn ? Color.onSelection : .primary)
        .background(isOn ? Color.selection : .clear, in: RoundedRectangle(cornerRadius: 6))
        .onContinuousHover {
            // The place on screen, because the place in the row also changes when the list scrolls.
            if case .active = $0 { model.pointerMoved(to: NSEvent.mouseLocation, over: item.id) }
        }
        .id(item.id)
    }

    private func label(_ item: SavedItem, isOn: Bool) -> some View {
        HStack(spacing: 9) {
            Image(systemName: item.type.symbol).font(.system(size: 13))
                .foregroundStyle(isOn ? Color.onSelection : .secondary).frame(width: 20).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name)
                Text(item.preview).font(.small).foregroundStyle(isOn ? Color.onSelection.opacity(0.85) : .secondary)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(.leading, 8).frame(height: Self.rowHeight).contentShape(Rectangle())
    }
}
