import SwiftUI

/// Where the user is in turning on one-step pasting. First launch and Settings each have their own.
final class PasteSetup: ObservableObject {
    /// `copy` means it stays off: the string is copied and the user presses ⌘V.
    enum Step { case choose, waiting, copy }
    @Published var step: Step { didSet { if step != oldValue { showsHelp = false } } }
    @Published var showsHelp = false
    init(_ step: Step) { self.step = step }
}

/// The steps shown while the macOS message and System Settings are open.
struct PasteSteps: View {
    @ObservedObject var setup: PasteSetup
    let ask: () -> Void, openSystemSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            step(1, "Click Open System Settings in the macOS message.")
            step(2, "Switch on Tuck in the list.")
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini).accessibilityHidden(true)
                Text("Waiting for you to switch it on…").foregroundStyle(.secondary)
                Spacer()
                if !setup.showsHelp { Button("Need help?") { setup.showsHelp = true }.buttonStyle(.link) }
            }
            .font(.small).padding(.top, 6)
            // Only on request, so its buttons never sit next to the same one in the macOS message.
            if setup.showsHelp { help }
        }
    }

    private var help: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider().padding(.vertical, 6)
            Text("The macOS message is gone").fontWeight(.medium)
            Button("Open System Settings", action: openSystemSettings).controlSize(.small)
            Text("Tuck is on, but nothing changes here").fontWeight(.medium).padding(.top, 6)
            Text("Remove Tuck from the list with the – button. Then ask again.").foregroundStyle(.secondary).fixedSize(
                horizontal: false, vertical: true)
            Button("Ask Again", action: ask).controlSize(.small)
        }
        .font(.small)
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(number)").monospacedDigit().foregroundStyle(.secondary).frame(width: 10, alignment: .trailing)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
