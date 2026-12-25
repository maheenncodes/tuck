import AppKit
import SwiftUI

extension View {
    /// The floating surface of the list, the add window and messages.
    func card(radius: CGFloat = 10) -> some View { modifier(Card(radius: radius)) }
}

extension EnvironmentValues {
    private struct DrawsPicture: EnvironmentKey { static let defaultValue = false }
    /// Pictures are drawn without a window, so there is nothing behind the card to show through.
    var drawsPicture: Bool {
        get { self[DrawsPicture.self] }
        set { self[DrawsPicture.self] = newValue }
    }
}

private struct Card: ViewModifier {
    let radius: CGFloat
    @Environment(\.drawsPicture) private var drawsPicture

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius)
        content
            .background { if drawsPicture { shape.fill(Color.window) } else { Translucent(radius: radius) } }
            .overlay { shape.strokeBorder(Color.line, lineWidth: 1).allowsHitTesting(false) }
    }
}

/// The material that Mac menus use.
private struct Translucent: NSViewRepresentable {
    let radius: CGFloat

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        view.maskImage = roundedCorners
        return view
    }
    func updateNSView(_ view: NSVisualEffectView, context: Context) {}

    /// A small image whose middle stretches, so it fits every size.
    private var roundedCorners: NSImage {
        let side = radius * 2 + 1
        let image = NSImage(size: NSSize(width: side, height: side), flipped: false) {
            NSBezierPath(roundedRect: $0, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
    }
}
