import AppKit
import SwiftUI
import TuckCore

/// Draws every screen with made-up data, without opening a window.
public enum ScreenPictures {
    public static func save(to folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let samples = try Samples()
        defer { samples.remove() }
        for (name, view) in screens(samples) {
            for scheme in [ColorScheme.light, .dark] {
                let file = folder.appendingPathComponent("\(name)-\(scheme == .dark ? "dark" : "light").png")
                try draw(view, scheme)?.write(to: file)
            }
        }
    }

    private static func draw(_ view: AnyView, _ scheme: ColorScheme) -> Data? {
        let host = NSHostingView(
            rootView: view.fixedSize().environment(\.colorScheme, scheme)
                .environment(\.drawsPicture, true).environment(\.controlActiveState, .key))
        host.appearance = NSAppearance(named: scheme == .dark ? .darkAqua : .aqua)
        host.frame.size = host.fittingSize
        host.layoutSubtreeIfNeeded()
        guard let image = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return nil }
        host.cacheDisplay(in: host.bounds, to: image)
        return image.representation(using: .png, properties: [:])
    }

    private static func screens(_ samples: Samples) -> [(String, AnyView)] {
        let settings = samples.settings
        let lock = PasswordLock(settings: settings) { _, answer in answer(true) }

        func list(
            _ library: Library, mayPaste: Bool = true, highlight: UUID? = nil, _ change: (ListModel) -> Void = { _ in }
        ) -> AnyView {
            let model = ListModel(library: library)
            model.opened(pointer: .zero, highlight: highlight)
            change(model)
            let status = SystemStatus(mayPaste: mayPaste, startsAtLogin: false)
            return AnyView(ListView(model: model, settings: settings, status: status, turnOnPasting: {}))
        }
        func editor(
            _ mode: EditorModel.Mode, text: String = "", _ change: (EditorModel) -> Void = { _ in }
        ) -> AnyView {
            let model = EditorModel(mode, text: text, library: samples.full, lock: lock)
            change(model)
            return AnyView(EditorView(model: model, save: {}, cancel: {}, delete: {}))
        }
        func setup(_ step: PasteSetup.Step, _ guide: PasteGuide, help: Bool) -> PasteSetup {
            let setup = PasteSetup(step, guide: guide)
            setup.showsHelp = help
            return setup
        }
        func settingsView(
            _ step: PasteSetup.Step = .off, mayPaste: Bool = false, help: Bool = false,
            _ guide: PasteGuide = .accessibility
        ) -> AnyView {
            AnyView(
                SettingsView(
                    settings: settings, status: SystemStatus(mayPaste: mayPaste, startsAtLogin: false),
                    setup: setup(step, guide, help: help), lock: lock, onRecording: { _ in }))
        }
        func welcome(
            _ step: PasteSetup.Step = .offer, mayPaste: Bool = false, _ guide: PasteGuide = .accessibility
        ) -> AnyView {
            AnyView(
                WelcomeView(
                    setup: setup(step, guide, help: false), settings: settings,
                    status: SystemStatus(mayPaste: mayPaste, startsAtLogin: false), hasItems: false, close: {},
                    addFirstItem: {}))
        }

        let last = samples.full.items.last!
        return [
            ("list", list(samples.full)),
            ("list-search", list(samples.full) { $0.query = "proxy" }),
            ("list-saved", list(samples.full, highlight: last.id) { $0.markSaved(last.id, thenClose: false) }),
            ("list-copied", list(samples.full, mayPaste: false) { $0.markCopied(samples.password.id) }),
            ("list-deleted", list(samples.few) { $0.delete(samples.few.items[1]) }),
            ("list-nothing-found", list(samples.full, mayPaste: false) { $0.query = "vpn" }),
            ("list-first-use", list(samples.none)),
            ("list-pasting-off", list(samples.full, mayPaste: false)),
            ("add-copied", editor(.copied, text: "https://staging.example.com/reports") { $0.name = "Reports" }),
            (
                "add-private",
                editor(.add, text: "made-up") { $0.name = "VPN password" }
            ),
            ("add-error", editor(.add) { _ = $0.save() }),
            ("edit-private", editor(.edit(samples.password))),
            ("message-problem", AnyView(MessageView(text: "Tuck could not check that it’s you."))),
            ("welcome", welcome()),
            ("welcome-steps", welcome(.waiting)),
            ("welcome-on", welcome(mayPaste: true)),
            ("welcome-off", welcome(.off)),
            ("welcome-macos-27", welcome(.waiting, .deviceControl)),
            ("welcome-macos-27.3", welcome(.offer, .protectionOverride)),
            ("welcome-macos-27.3-steps", welcome(.waiting, .protectionOverride)),
            ("settings", settingsView(mayPaste: true)),
            ("settings-pasting-off", settingsView()),
            ("settings-turn-on", settingsView(.offer)),
            ("settings-steps", settingsView(.waiting)),
            ("settings-help", settingsView(.waiting, help: true)),
            ("settings-macos-27.3-help", settingsView(.waiting, help: true, .protectionOverride)),
            (
                "menu-bar-icon",
                AnyView(Image(nsImage: Logo.menuBar).renderingMode(.template).padding(4).background(Color.window))
            ),
        ]
    }
}

/// Made-up items in a temporary folder.
private struct Samples {
    let settings: AppSettings
    let full: Library
    let few: Library
    let none: Library
    let password: SavedItem
    private let folder: URL
    private let settingsName = "tuck-pictures-\(UUID().uuidString)"

    init() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(settingsName)
        func library(_ name: String) -> Library {
            Library(folder: folder.appendingPathComponent(name), secrets: MemorySecretStore())
        }
        self.folder = folder
        settings = AppSettings(defaults: UserDefaults(suiteName: settingsName)!)
        full = library("full")
        few = library("few")
        none = library("none")

        try full.add(name: "Server login", text: "ssh -J proxy deploy@server.example.com", type: .command)
        try full.add(name: "Start proxy", text: "ssh -N -L 8080:localhost:80 proxy", type: .command)
        password = try full.add(name: "Staging password", text: "example-password", type: .password)
        try full.add(name: "Staging dashboard", text: "https://staging.example.com/dashboard", type: .link)
        try full.add(name: "Test account email", text: "test.user@example.com", type: .text)
        for name in ["Meeting link", "Old address", "Home address"] {
            try few.add(name: name, text: "Example text", type: .text)
        }
    }

    func remove() {
        try? FileManager.default.removeItem(at: folder)
        UserDefaults.standard.removePersistentDomain(forName: settingsName)
    }
}
