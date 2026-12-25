import SwiftUI
import TuckCore

// The standard Mac sizes and colours, so Tuck follows the user's accent colour, light or dark
// setting and accessibility options.

extension Font {
    static let main = Font.system(size: 13)
    static let small = Font.system(size: 11)
}

extension Color {
    static let line = Color(nsColor: .separatorColor)
    static let selection = Color(nsColor: .selectedContentBackgroundColor)
    static let onSelection = Color(nsColor: .alternateSelectedControlTextColor)
    static let field = Color(nsColor: .textBackgroundColor)
    static let window = Color(nsColor: .windowBackgroundColor)
}

extension ItemType {
    var symbol: String {
        switch self {
        case .link: "link"
        case .command: "terminal"
        case .password: "key"
        case .text: "text.alignleft"
        }
    }
}

struct IconButton: View {
    let symbol: String
    let label: String
    var keys = ""
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12)).frame(width: 24, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label).help(keys.isEmpty ? label : "\(label)  \(keys)")
    }
}

/// A switch that asks before it moves, because turning it can fail.
struct AskingSwitch: View {
    let label: String
    let isOn: Bool
    let flip: () -> Void

    var body: some View {
        Toggle(label, isOn: Binding(get: { isOn }, set: { _ in flip() }))
            .toggleStyle(.switch).controlSize(.small).labelsHidden()
    }
}

extension Text {
    /// Grey text that takes as many lines as it needs.
    func explanation() -> some View {
        foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
    }
}
