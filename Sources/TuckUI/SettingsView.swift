import AppKit
import SwiftUI
import TuckCore

/// Things only macOS knows, refreshed while a screen that shows them is open.
final class AppStatus: ObservableObject {
    @Published var mayPaste = false
    @Published var startsAtLogin = false
    @Published var loginProblem: String?
    @Published var shortcutProblem: String?
}

struct SettingsView: View {
    @ObservedObject var settings: AppSettings
    @ObservedObject var status: AppStatus
    @ObservedObject var setup: PasteSetup
    let askToPaste: () -> Void, openSystemSettings: () -> Void, cancelPasting: () -> Void, flipLogin: () -> Void
    /// Global shortcuts rest while a new one is being recorded.
    let recording: (Bool) -> Void
    @State private var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            group {
                row("Open my strings", "Some apps also use ⌘⇧V. If they clash, pick another.") {
                    ShortcutButton(
                        label: "Change the shortcut that opens your strings", shortcut: $settings.openShortcut,
                        other: settings.saveShortcut, note: $note, recording: recording)
                }
                Divider().padding(.leading, 12)
                row(
                    "Save what I just copied",
                    status.shortcutProblem ?? note ?? "Click a shortcut, then press the new keys."
                ) {
                    ShortcutButton(
                        label: "Change the shortcut that saves what you copied", shortcut: $settings.saveShortcut,
                        other: settings.openShortcut, note: $note, recording: recording)
                }
            }
            group {
                row(
                    "One-step pasting",
                    status.mayPaste
                        ? "Choose a string and it is pasted at your cursor."
                        : "Off. After choosing a string, you press ⌘V yourself."
                ) {
                    if status.mayPaste {
                        Label("On", systemImage: "checkmark.circle.fill").foregroundStyle(.secondary)
                    } else if setup.step == .copy {
                        Button("Turn On…") { setup.step = .choose }
                    } else if setup.step == .waiting {
                        Button("Cancel", action: cancelPasting)
                    }
                }
                if !status.mayPaste, setup.step != .copy { pasteSetup }
                Divider().padding(.leading, 12)
                row("Start at login", status.loginProblem ?? "") {
                    Switch(label: "Start at login", isOn: status.startsAtLogin, flip: flipLogin)
                }
            }
            .padding(.top, 8)
            Text("Everything is pasted as plain text and stays on this Mac.").font(.small).foregroundStyle(.secondary)
                .padding(.horizontal, 12)
        }
        .font(.main).padding(20).frame(width: 460).background(Color(nsColor: .windowBackgroundColor))
    }

    /// Opens up under its own row, so turning pasting on never leaves Settings.
    private var pasteSetup: some View {
        VStack(alignment: .leading, spacing: 10) {
            if setup.step == .choose {
                Text(
                    "macOS asks for your permission next. In its message, click Open System Settings, then switch on Tuck. This window stays on screen."
                )
                .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    Spacer()
                    Button("Cancel", action: cancelPasting)
                    Button("Continue", action: askToPaste).buttonStyle(.borderedProminent)
                }
            } else {
                PasteSteps(setup: setup, ask: askToPaste, openSystemSettings: openSystemSettings)
            }
        }
        .padding(12).background(Color.field.opacity(0.6), in: RoundedRectangle(cornerRadius: 6)).padding(
            [.horizontal, .bottom], 10)
    }

    /// The grouped boxes that System Settings uses.
    private func group<C: View>(@ViewBuilder _ rows: () -> C) -> some View {
        VStack(spacing: 0, content: rows).background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.line.opacity(0.6)).allowsHitTesting(false) }
    }
    private func row<C: View>(_ title: String, _ detail: String, @ViewBuilder _ control: () -> C) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if !detail.isEmpty {
                    Text(detail).font(.small).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
            control()
        }
        .padding(.horizontal, 12).padding(.vertical, 8).frame(minHeight: 38)
    }
}

/// Click, then press the new keys. Esc keeps the old ones.
struct ShortcutButton: View {
    let label: String
    @Binding var shortcut: Shortcut
    let other: Shortcut
    @Binding var note: String?
    let recording: (Bool) -> Void
    @State private var monitor: Any?

    var body: some View {
        let on = monitor != nil
        Button {
            on ? stop() : start()
        } label: {
            Text(on ? "Press keys…" : shortcut.label).foregroundStyle(on ? Color.accentColor : .primary).frame(
                minWidth: 72)
        }
        .accessibilityLabel(label).accessibilityValue(shortcut.label)
        .onDisappear(perform: stop)
        // Leaving Settings, or closing it, ends recording. Otherwise both shortcuts would stay off.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in stop() }
    }

    private func start() {
        note = nil
        recording(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { event in
            if event.type == .leftMouseDown {
                DispatchQueue.main.async { stop() }
                return event
            }
            handle(event)
            return nil
        }
    }
    private func stop() {
        guard let m = monitor else { return }
        NSEvent.removeMonitor(m)
        monitor = nil
        recording(false)
    }
    private func handle(_ event: NSEvent) {
        if event.keyCode == 53 { return stop() }
        guard let new = Shortcut(event) else {
            note = "Use a letter or a number."
            return
        }
        if let problem = new.problem(other: other) {
            note = problem
            return
        }
        shortcut = new
        note = "Shortcut changed to \(new.label)."
        stop()
    }
}

extension Shortcut {
    init?(_ event: NSEvent) {
        let flags = event.modifierFlags
        var m: Modifiers = []
        if flags.contains(.control) { m.insert(.control) }
        if flags.contains(.option) { m.insert(.option) }
        if flags.contains(.command) { m.insert(.command) }
        if flags.contains(.shift) { m.insert(.shift) }
        guard let key = Keyboard.character(event.keyCode, command: true) ?? Keyboard.character(event.keyCode),
            key.count == 1,
            let c = key.first, c.isLetter || c.isNumber
        else { return nil }
        self.init(keyCode: event.keyCode, modifiers: m, key: key)
    }
}
