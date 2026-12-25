import SwiftUI
import TuckCore

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var status: SystemStatus
    @ObservedObject var setup: PasteSetup
    let lock: PasswordLock
    let onRecording: (Bool) -> Void
    @State private var shortcutNote: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            group {
                openShortcut
                line
                saveShortcut
            }
            group {
                oneStepPasting
                if !status.mayPaste, setup.step != .off { pasteSetup }
                line
                passwords
                line
                startAtLogin
            }
        }
        .font(.main).padding(20).frame(width: 460).background(Color.window)
    }

    // MARK: Rows

    private var openShortcut: some View {
        row("Open Tuck", "Some apps also use ⌘⇧V. If they clash, pick another.") {
            ShortcutButton(
                label: "Change the shortcut that opens Tuck", shortcut: $settings.openShortcut,
                other: settings.saveShortcut, note: $shortcutNote, onRecording: onRecording)
        }
    }
    private var saveShortcut: some View {
        row(
            "Save what I just copied",
            status.shortcutProblem ?? shortcutNote ?? "To change a shortcut, click it and press the new keys."
        ) {
            ShortcutButton(
                label: "Change the shortcut that saves what you copied", shortcut: $settings.saveShortcut,
                other: settings.openShortcut, note: $shortcutNote, onRecording: onRecording)
        }
    }
    private var oneStepPasting: some View {
        row(
            "One-step pasting",
            status.mayPaste
                ? "On. Pick an item and Tuck pastes it for you."
                : "Off. Pick an item, then press ⌘V to paste it."
        ) {
            if status.mayPaste {
                Label("On", systemImage: "checkmark.circle.fill").foregroundStyle(.secondary)
            } else if setup.step == .off {
                Button("Turn On…") { setup.step = .offer }
            } else if setup.step == .waiting {
                Button("Cancel") { setup.leave(for: .off) }
            }
        }
    }
    private var passwords: some View {
        row(
            "Ask before using private items",
            "Use Touch ID, or your Mac password, before Tuck pastes, copies or shows a private item."
        ) {
            AskingSwitch(
                label: "Ask before using private items", isOn: settings.asksBeforePasswords, flip: lock.flip)
        }
    }
    private var startAtLogin: some View {
        row("Start at login", status.loginProblem) {
            AskingSwitch(label: "Start at login", isOn: status.startsAtLogin, flip: status.flipLogin)
        }
    }

    /// Opens under its own row, so turning pasting on never leaves Settings.
    private var pasteSetup: some View {
        VStack(alignment: .leading, spacing: 10) {
            if setup.step == .offer {
                Text(setup.guide.whatHappensNext).fixedSize(horizontal: false, vertical: true)
                Text(PasteGuide.why).explanation()
                HStack(spacing: 8) {
                    Spacer()
                    Button("Cancel") { setup.leave(for: .off) }
                    Button("Continue", action: setup.ask).buttonStyle(.borderedProminent)
                }
            } else {
                PasteSteps(setup: setup)
            }
        }
        .padding(12).background(Color.field.opacity(0.6), in: RoundedRectangle(cornerRadius: 6))
        .padding([.horizontal, .bottom], 10)
    }

    // MARK: Building blocks, like the ones in System Settings

    private var line: some View { Divider().padding(.leading, 12) }

    private func group<Rows: View>(@ViewBuilder _ rows: () -> Rows) -> some View {
        let box = RoundedRectangle(cornerRadius: 8)
        return VStack(spacing: 0, content: rows).background(.quaternary.opacity(0.5), in: box)
            .overlay { box.strokeBorder(Color.line.opacity(0.6)).allowsHitTesting(false) }
    }
    private func row<Control: View>(
        _ title: String, _ detail: String?, @ViewBuilder _ control: () -> Control
    ) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail { Text(detail).explanation().font(.small) }
            }
            Spacer(minLength: 0)
            control()
        }
        .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 38)
    }
}
