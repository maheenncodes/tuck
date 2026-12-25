import SwiftUI
import TuckMac

/// What to do in System Settings. It stays on screen while the user is there.
struct PasteSteps: View {
    @ObservedObject var setup: PasteSetup

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(setup.guide.steps.enumerated()), id: \.offset) { index, text in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(index + 1)").monospacedDigit().foregroundStyle(.secondary)
                        .frame(width: 10, alignment: .trailing)
                    Text(text).fixedSize(horizontal: false, vertical: true)
                }
            }
            if setup.guide == .protectionOverride { chooseApps }
            waiting
            // Only when asked for, so its buttons are never next to the same ones in the macOS message.
            if setup.showsHelp { help }
        }
    }

    /// These versions may not show a message with its own button to System Settings.
    @ViewBuilder private var chooseApps: some View {
        if let alternative = setup.guide.alternative {
            Text(alternative).explanation().font(.small).padding(.leading, 18)
        }
        Button("Open System Settings", action: PastePermission.openSystemSettings).controlSize(.small)
            .padding(.leading, 18).padding(.top, 4)
    }

    private var waiting: some View {
        HStack(spacing: 6) {
            ProgressView().controlSize(.mini).accessibilityHidden(true)
            Text("Waiting for your permission…").foregroundStyle(.secondary)
            Spacer()
            if !setup.showsHelp { Button("Need help?") { setup.showsHelp = true }.buttonStyle(.link) }
        }
        .font(.small).padding(.top, 6)
    }

    private var help: some View {
        VStack(alignment: .leading, spacing: 6) {
            Divider().padding(.vertical, 6)
            if setup.guide != .protectionOverride {
                Text("The macOS message is gone").fontWeight(.medium)
                Button("Open System Settings", action: PastePermission.openSystemSettings).controlSize(.small)
                    .padding(.bottom, 6)
            }
            Text("Tuck is on, but nothing changes here").fontWeight(.medium)
            Text("Remove Tuck from the list with the – button. Then ask again.").explanation()
            Button("Ask Again", action: setup.ask).controlSize(.small)
        }
        .font(.small)
    }
}
