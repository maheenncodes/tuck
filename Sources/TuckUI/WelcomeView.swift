import SwiftUI
import TuckCore

/// First launch. Later, one-step pasting is turned on inside Settings.
struct WelcomeView: View {
    @ObservedObject var model: PasteSetup
    @ObservedObject var settings: AppSettings
    @ObservedObject var status: AppStatus
    let allow: () -> Void, openSystemSettings: () -> Void
    /// Nil when nothing is saved yet. Adding the first string is offered instead.
    let done: (() -> Void)?
    let addFirst: () -> Void

    /// The introduction is for first launch only, and makes way for the steps.
    private var isShort: Bool { model.step == .waiting }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(nsImage: Logo.iconImage(isShort ? 44 : 64)).padding(.leading, isShort ? -4 : -6).padding(.bottom, 8)
                .accessibilityHidden(true)
            if !isShort { introduction }
            if status.mayPaste {
                title("One-step pasting is on", symbol: "checkmark.circle.fill")
                detail(
                    "Press \(settings.openShortcut.label) in any app and choose a string. It is pasted at your cursor.")
                buttons { finish }
            } else {
                switch model.step {
                case .choose:
                    title("Turn on one-step pasting?")
                    detail(
                        "With it on, you choose a string and Tuck pastes it. With it off, Tuck only copies the string and you press ⌘V each time."
                    )
                    Text("What happens next").fontWeight(.medium).padding(.top, 14)
                    detail(
                        "macOS asks for your permission and takes you to System Settings, where you switch on Tuck. The steps stay on screen."
                    )
                    buttons {
                        Button("Not now") { if let done { done() } else { model.step = .copy } }
                        Button("Continue", action: allow).buttonStyle(.borderedProminent)
                    }
                case .waiting:
                    title("Switch on Tuck")
                    PasteSteps(setup: model, ask: allow, openSystemSettings: openSystemSettings).padding(.top, 8)
                case .copy:
                    title("You’ll press ⌘V yourself")
                    detail(
                        "Choose a string to copy it, then press ⌘V. You can turn on one-step pasting at any time in Settings."
                    )
                    buttons {
                        Button("Back") { model.step = .choose }
                        finish
                    }
                }
            }
        }
        .font(.main).padding(EdgeInsets(top: 32, leading: isShort ? 20 : 28, bottom: 20, trailing: isShort ? 20 : 28))
        .frame(width: isShort ? 340 : 440, alignment: .leading)
        .background(Color(nsColor: .windowBackgroundColor)).ignoresSafeArea()
    }

    @ViewBuilder private var introduction: some View {
        Text("Welcome to Tuck").font(.system(size: 20, weight: .semibold)).accessibilityAddTraits(.isHeader)
        Text("Save the links, commands and passwords you use often, and paste them from any app.")
            .foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.top, 4)
        HStack(spacing: 4) {
            Text("Open your strings with").padding(.trailing, 4)
            ForEach(Array(settings.openShortcut.label.enumerated()), id: \.offset) { _, key in
                Text(String(key)).frame(width: 24, height: 22)
                    .background(Color.field, in: RoundedRectangle(cornerRadius: 5))
                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(Color.line) }
            }
        }
        .padding(.top, 16).accessibilityElement(children: .ignore).accessibilityLabel(
            "Open your strings with " + settings.openShortcut.label)
        HStack(spacing: 6) {
            Image(nsImage: Logo.menuBar).renderingMode(.template).accessibilityHidden(true)
            Text("Tuck lives in your menu bar, near the Wi-Fi icon.")
        }
        .padding(.top, 12)
        Divider().padding(.vertical, 18)
    }

    private func title(_ text: String, symbol: String? = nil) -> some View {
        HStack(spacing: 5) {
            if let symbol { Image(systemName: symbol).foregroundStyle(.green).accessibilityHidden(true) }
            Text(text).fontWeight(.semibold).accessibilityAddTraits(.isHeader)
        }
    }
    private func detail(_ text: String) -> some View {
        Text(text).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true).padding(.top, 5)
    }
    private func buttons<C: View>(@ViewBuilder _ content: () -> C) -> some View {
        HStack(spacing: 8) {
            Spacer()
            content()
        }.padding(.top, 20)
    }
    @ViewBuilder private var finish: some View {
        if let done {
            Button("Done", action: done).buttonStyle(.borderedProminent)
        } else {
            Button("Add my first string", action: addFirst).buttonStyle(.borderedProminent)
        }
    }
}
