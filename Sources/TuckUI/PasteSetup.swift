import SwiftUI
import TuckCore

/// Where the user is in turning on one-step pasting. First launch and Settings each have their own.
final class PasteSetup: ObservableObject {
    /// `copy` means it stays off: the string is copied and the user presses ⌘V.
    enum Step { case choose, waiting, copy }
    @Published var step: Step { didSet { if step != oldValue { showsHelp = false } } }
    @Published var showsHelp = false
    let guide: PasteGuide
    init(_ step: Step, guide: PasteGuide = .current) {
        self.step = step
        self.guide = guide
    }
}

/// The steps shown while the macOS message and System Settings are open.
struct PasteSteps: View {
    @ObservedObject var setup: PasteSetup
    let ask: () -> Void, openSystemSettings: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(setup.guide.steps.enumerated()), id: \.offset) { step($0.offset + 1, $0.element) }
            if let other = setup.guide.alternative {
                Text(other).font(.small).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    .padding(.leading, 18)
            }
            // It is not certain that these versions show a message with a button of its own.
            if setup.guide == .protectionOverride {
                Button("Open System Settings", action: openSystemSettings).controlSize(.small).padding(.leading, 18)
                    .padding(.top, 4)
            }
            HStack(spacing: 6) {
                ProgressView().controlSize(.mini).accessibilityHidden(true)
                Text("Waiting for your permission…").foregroundStyle(.secondary)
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
            if setup.guide != .protectionOverride {
                Text("The macOS message is gone").fontWeight(.medium)
                Button("Open System Settings", action: openSystemSettings).controlSize(.small).padding(.bottom, 6)
            }
            Text("Tuck is on, but nothing changes here").fontWeight(.medium)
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
