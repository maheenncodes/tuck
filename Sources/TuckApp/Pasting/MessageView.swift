import SwiftUI

/// Says why a chosen item could not be used.
struct MessageView: View {
    let text: String

    var body: some View {
        Text(text).font(.main).lineLimit(3).fixedSize(horizontal: false, vertical: true)
            // Long text needs a fixed width, so that its height is measured with the right line breaks.
            .frame(width: text.count > 40 ? 280 : nil, alignment: .leading)
            .padding(.horizontal, 12).padding(.vertical, 9).card(radius: 8)
    }
}
