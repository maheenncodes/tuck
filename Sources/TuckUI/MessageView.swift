import SwiftUI

/// The short message after choosing or saving a string.
struct MessageView: View {
    let text: String
    let offer: (() -> Void)?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(text).font(.main).lineLimit(3).fixedSize(horizontal: false, vertical: true)
            if let offer { Button("Turn on one-step pasting…", action: offer).controlSize(.small) }
        }
        // A fixed width for long text, so that its height is measured with the line breaks it will have.
        .frame(width: text.count > 40 ? 280 : nil, alignment: .leading).padding(.horizontal, 12).padding(.vertical, 9)
        .card(radius: 8)
    }
}
