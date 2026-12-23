import AppKit
import SwiftUI
import TuckCore

// Sizes, colours and controls are the standard Mac ones, so the app follows the user's accent colour,
// light or dark setting and accessibility options like any other utility.

extension StringType {
    var symbol: String {
        switch self {
        case .url: return "link"
        case .command: return "terminal"
        case .password: return "key"
        case .text: return "text.alignleft"
        }
    }
}

extension Font {
    static let main = Font.system(size: 13)
    static let small = Font.system(size: 11)
}

extension Color {
    static let line = Color(nsColor: .separatorColor)
    static let selection = Color(nsColor: .selectedContentBackgroundColor)
    static let onSelection = Color(nsColor: .alternateSelectedControlTextColor)
    static let field = Color(nsColor: .textBackgroundColor)
}

/// A small icon button with a full-size target.
struct IconButton: View {
    let symbol: String, label: String
    var keys = ""
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12)).frame(width: 24, height: 28).contentShape(Rectangle())
        }
        .buttonStyle(.plain).accessibilityLabel(label).help(keys.isEmpty ? label : "\(label)  \(keys)")
    }
}

struct Switch: View {
    let label: String
    let isOn: Bool
    let flip: () -> Void
    var body: some View {
        Toggle(label, isOn: Binding(get: { isOn }, set: { _ in flip() })).toggleStyle(.switch).controlSize(.small)
            .labelsHidden()
    }
}

extension EnvironmentValues {
    private struct FlatKey: EnvironmentKey { static let defaultValue = false }
    /// Pictures are drawn without a window, so there is nothing behind them for the material to show.
    var flatCards: Bool {
        get { self[FlatKey.self] }
        set { self[FlatKey.self] = newValue }
    }
}

/// The translucent material that menus and popovers use.
private struct Material: NSViewRepresentable {
    let radius: CGFloat
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        let side = radius * 2 + 1
        let mask = NSImage(size: NSSize(width: side, height: side), flipped: false) {
            NSBezierPath(roundedRect: $0, xRadius: radius, yRadius: radius).fill()
            return true
        }
        mask.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        mask.resizingMode = .stretch
        view.maskImage = mask
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}
}

private struct Card: ViewModifier {
    let radius: CGFloat
    @Environment(\.flatCards) private var flat
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .background {
                if flat { shape.fill(Color(nsColor: .windowBackgroundColor)) } else { Material(radius: radius) }
            }
            .overlay { shape.strokeBorder(Color.line, lineWidth: 1).allowsHitTesting(false) }
    }
}

extension View {
    /// The floating surface used by the dropdown, editor and messages.
    func card(radius: CGFloat = 10) -> some View { modifier(Card(radius: radius)) }
}
