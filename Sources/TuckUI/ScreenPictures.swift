import AppKit
import SwiftUI
import TuckCore

/// Draws the screens without any window, for reviewing how they look.
public enum ScreenPictures {
    public static func save(to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent("clip-pictures-\(UUID().uuidString)")
        let suite = temp.lastPathComponent
        defer {
            try? FileManager.default.removeItem(at: temp)
            UserDefaults.standard.removePersistentDomain(forName: suite)
        }
        let settings = AppSettings(defaults: UserDefaults(suiteName: suite)!)
        let full = StringLibrary(directory: temp.appendingPathComponent("full"), secrets: MemorySecretStore())
        let none = StringLibrary(directory: temp.appendingPathComponent("none"), secrets: MemorySecretStore())
        try full.add(name: "Server login", text: "ssh -J proxy deploy@server.example.com", type: .command)
        try full.add(name: "Start proxy", text: "ssh -N -L 8080:localhost:80 proxy", type: .command)
        let password = try full.add(name: "Staging password", text: "example-password", type: .password)
        try full.add(name: "Staging dashboard", text: "https://staging.example.com/dashboard", type: .url)
        try full.add(name: "Test account email", text: "test.user@example.com", type: .text)

        let short = StringLibrary(directory: temp.appendingPathComponent("short"), secrets: MemorySecretStore())
        for n in ["Meeting link", "Old address", "Home address"] {
            try short.add(name: n, text: "Example text", type: .text)
        }

        func dropdown(_ library: StringLibrary, paste: Bool = true, _ change: (DropdownModel) -> Void = { _ in })
            -> AnyView
        {
            let model = DropdownModel(library: library)
            model.opened(pointer: .zero)
            change(model)
            return AnyView(
                DropdownView(
                    model: model, settings: settings, canPaste: { paste }, turnOnPasting: {}, pointer: { .zero }))
        }
        func editor(_ model: EditorModel, _ change: (EditorModel) -> Void = { _ in }) -> AnyView {
            change(model)
            return AnyView(EditorView(model: model, save: {}, cancel: {}, delete: {}))
        }
        func status(_ allowed: Bool) -> AppStatus {
            let s = AppStatus()
            s.mayPaste = allowed
            return s
        }
        func settingsView(
            _ allowed: Bool, _ step: PasteSetup.Step = .copy, help: Bool = false, guide: PasteGuide = .accessibility
        ) -> AnyView {
            let setup = PasteSetup(step, guide: guide)
            setup.showsHelp = help
            return AnyView(
                SettingsView(
                    settings: settings, status: status(allowed), setup: setup, askToPaste: {}, openSystemSettings: {},
                    cancelPasting: {}, flipLogin: {}, recording: { _ in }))
        }
        func welcome(_ allowed: Bool, _ step: PasteSetup.Step = .choose, guide: PasteGuide = .accessibility) -> AnyView
        {
            let m = PasteSetup(step, guide: guide)
            return AnyView(
                WelcomeView(
                    model: m, settings: settings, status: status(allowed), allow: {}, openSystemSettings: {}, done: nil,
                    addFirst: {}))
        }
        let screens: [(String, AnyView)] = [
            ("01-dropdown", dropdown(full)),
            ("02-search", dropdown(full) { $0.query = "proxy" }),
            ("03-no-match", dropdown(full, paste: false) { $0.query = "vpn" }),
            ("04-first-use", dropdown(none)),
            ("05-deleted", dropdown(short) { $0.delete(short.items[1]) }),
            (
                "06-save-copied",
                editor(EditorModel(mode: .copied, text: "https://staging.example.com/reports", library: full)) {
                    $0.name = "Reports"
                }
            ),
            (
                "07-add-password",
                editor(EditorModel(mode: .add, library: full)) {
                    $0.text = "made-up"
                    $0.name = "VPN password"
                }
            ),
            ("08-edit-password", editor(EditorModel(mode: .edit(password), library: full))),
            ("09-add-error", editor(EditorModel(mode: .add, library: full)) { _ = $0.save() }),
            ("10-settings-allowed", settingsView(true)),
            ("11-settings-not-allowed", settingsView(false)),
            ("12-welcome", welcome(false)),
            ("13-welcome-copy", welcome(false, .copy)),
            ("15-welcome-waiting", welcome(false, .waiting)),
            ("18-settings-turn-on", settingsView(false, .choose)),
            ("19-settings-waiting", settingsView(false, .waiting)),
            ("20-settings-help", settingsView(false, .waiting, help: true)),
            ("23-macos-27-waiting", welcome(false, .waiting, guide: .deviceControl)),
            ("24-macos-27.3-welcome", welcome(false, guide: .protectionOverride)),
            ("25-macos-27.3-waiting", welcome(false, .waiting, guide: .protectionOverride)),
            ("26-macos-27.3-settings", settingsView(false, .waiting, help: true, guide: .protectionOverride)),
            ("16-welcome-on", welcome(true)),
            ("17-copy-only-hint", dropdown(full, paste: false)),
            (
                "21-menu-bar-icon",
                AnyView(
                    Image(nsImage: Logo.menuBar).renderingMode(.template).foregroundStyle(.primary).padding(4)
                        .background(Color(nsColor: .windowBackgroundColor)))
            ),
            (
                "22-saved",
                dropdown(full) {
                    $0.opened(pointer: .zero, select: full.items.last?.id)
                    $0.savedID = full.items.last?.id
                }
            ),
            (
                "14-message",
                AnyView(
                    MessageView(
                        text:
                            "Copied. Press ⌘V to paste. This password stays on the clipboard until you copy something else.",
                        offer: {}))
            ),
        ]
        for (name, view) in screens {
            for scheme in [ColorScheme.light, .dark] {
                let host = NSHostingView(
                    rootView: view.fixedSize().environment(\.colorScheme, scheme)
                        .environment(\.flatCards, true).environment(\.controlActiveState, .key))
                host.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
                host.frame = CGRect(origin: .zero, size: host.fittingSize)
                host.layoutSubtreeIfNeeded()
                guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { continue }
                host.cacheDisplay(in: host.bounds, to: rep)
                let file = folder.appendingPathComponent("\(name)-\(scheme == .dark ? "dark" : "light").png")
                try rep.representation(using: .png, properties: [:])?.write(to: file)
            }
        }
    }
}
