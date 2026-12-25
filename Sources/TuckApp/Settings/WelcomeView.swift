import SwiftUI
import TuckCore

/// The first launch: what Tuck does, how to save and paste, and an offer of one-step pasting.
struct WelcomeView: View {
    @ObservedObject var setup: PasteSetup
    @ObservedObject var settings: AppSettings
    @ObservedObject var status: SystemStatus
    /// Without any items yet, the last button adds the first one.
    let hasItems: Bool
    let close: () -> Void
    let addFirstItem: () -> Void

    /// The introduction makes way for the steps.
    private var isCompact: Bool { setup.step == .waiting && !status.mayPaste }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(nsImage: Logo.icon(isCompact ? 44 : 64)).padding(.leading, isCompact ? -4 : -6)
                .padding(.bottom, 8).accessibilityHidden(true)
            if !isCompact { introduction }
            if status.mayPaste {
                isOn
            } else {
                switch setup.step {
                case .offer: offer
                case .waiting: steps
                case .off: isOff
                }
            }
        }
        .font(.main).padding(.top, 32).padding(.bottom, 20).padding(.horizontal, isCompact ? 20 : 28)
        .frame(width: isCompact ? 340 : 440, alignment: .leading)
        .background(Color.window).ignoresSafeArea()
    }

    private var introduction: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Welcome to Tuck").font(.system(size: 20, weight: .semibold)).accessibilityAddTraits(.isHeader)
            Text("Keep the links, commands and other text you use often, and paste them into any app.")
                .explanation().padding(.top, 4)
            VStack(alignment: .leading, spacing: 12) {
                howTo("To save", "Copy some text with ⌘C. Then press", settings.saveShortcut, "and give it a name.")
                howTo("To paste", "Press", settings.openShortcut, "in any app and pick what you need.")
            }
            .padding(.top, 16)
            HStack(spacing: 6) {
                Image(nsImage: Logo.menuBar).renderingMode(.template).accessibilityHidden(true)
                Text("Tuck is always in your menu bar, near the Wi-Fi icon.").foregroundStyle(.secondary)
            }
            .padding(.top, 14)
            Divider().padding(.vertical, 18)
        }
    }
    private func howTo(_ title: String, _ before: String, _ shortcut: Shortcut, _ after: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).fontWeight(.semibold)
            (Text(before + " ") + Text(shortcut.label).fontWeight(.semibold).foregroundColor(.primary)
                + Text(" " + after)).explanation()
        }
    }

    // MARK: One-step pasting

    @ViewBuilder private var offer: some View {
        title("Let Tuck paste for you?")
        Text("If you turn this on, Tuck pastes what you pick. If not, Tuck copies it and you press ⌘V to paste.")
            .explanation().padding(.top, 5)
        Text(setup.guide.whatHappensNext + " " + PasteGuide.why).explanation().padding(.top, 8)
        buttons {
            Button("Not now") { setup.leave(for: .off) }
            Button("Turn On…", action: setup.ask).buttonStyle(.borderedProminent)
        }
    }
    @ViewBuilder private var steps: some View {
        title(setup.guide.title)
        PasteSteps(setup: setup).padding(.top, 8)
    }
    @ViewBuilder private var isOn: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.green).accessibilityHidden(true)
            title("Tuck will paste for you")
        }
        Text("Press \(settings.openShortcut.label) in any app and pick an item. It appears at your cursor.")
            .explanation().padding(.top, 5)
        buttons { finish }
    }
    @ViewBuilder private var isOff: some View {
        title("Tuck will copy, and you paste")
        Text("Pick an item, then press ⌘V. You can let Tuck paste for you at any time in Settings.")
            .explanation().padding(.top, 5)
        buttons {
            Button("Back") { setup.step = .offer }
            finish
        }
    }

    private func title(_ text: String) -> some View {
        Text(text).fontWeight(.semibold).accessibilityAddTraits(.isHeader)
    }
    private func buttons<Buttons: View>(@ViewBuilder _ buttons: () -> Buttons) -> some View {
        HStack(spacing: 8) {
            Spacer()
            buttons()
        }
        .padding(.top, 20)
    }
    private var finish: some View {
        Button(hasItems ? "Done" : "Add my first item", action: hasItems ? close : addFirstItem)
            .buttonStyle(.borderedProminent)
    }
}
