import AppKit
import SwiftUI
import TuckCore
import TuckMac

/// Click it, then press the new keys. Escape or clicking elsewhere keeps the old ones.
struct ShortcutButton: View {
    let label: String
    @Binding var shortcut: Shortcut
    let other: Shortcut
    /// Tells the user what is wrong with the keys they pressed.
    @Binding var note: String?
    let onRecording: (Bool) -> Void
    @State private var monitor: Any?

    private var isRecording: Bool { monitor != nil }

    var body: some View {
        Button {
            isRecording ? stop() : start()
        } label: {
            Text(isRecording ? "Press keys…" : shortcut.label)
                .foregroundStyle(isRecording ? Color.accentColor : .primary).frame(minWidth: 72)
        }
        .accessibilityLabel(label).accessibilityValue(shortcut.label)
        .onDisappear(perform: stop)
        // Leaving Settings ends recording too. Otherwise both shortcuts would stay off.
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in stop() }
    }

    private func start() {
        note = nil
        onRecording(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .leftMouseDown]) { event in
            guard event.type == .keyDown else {
                DispatchQueue.main.async(execute: stop)
                return event
            }
            record(event)
            return nil
        }
    }

    private func stop() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        onRecording(false)
    }

    private func record(_ event: NSEvent) {
        if KeyPress(event)?.key == .escape { return stop() }
        guard let new = Shortcut(event) else {
            note = "Use a letter or a number."
            return
        }
        note = new.problem(other: other)
        guard note == nil else { return }
        shortcut = new
        note = "Shortcut changed to \(new.label)."
        stop()
    }
}
