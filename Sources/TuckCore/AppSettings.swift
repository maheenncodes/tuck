import Combine
import Foundation

/// What Tuck remembers between launches, apart from the items.
public final class AppSettings: ObservableObject {
    @Published public var openShortcut: Shortcut { didSet { store(openShortcut, "openShortcut") } }
    @Published public var saveShortcut: Shortcut { didSet { store(saveShortcut, "saveShortcut") } }
    /// The welcome screen has been closed.
    @Published public var welcomed: Bool { didSet { defaults.set(welcomed, forKey: "welcomed") } }
    /// The reminder about one-step pasting in the list was closed.
    @Published public var hidesPasteHint: Bool { didSet { defaults.set(hidesPasteHint, forKey: "hidesPasteHint") } }

    /// Touch ID is needed before a saved password is used.
    @Published public var asksBeforePasswords: Bool {
        didSet { defaults.set(asksBeforePasswords, forKey: "asksBeforePasswords") }
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
        openShortcut = Self.shortcut("openShortcut", in: defaults) ?? .openDefault
        saveShortcut = Self.shortcut("saveShortcut", in: defaults) ?? .saveDefault
        welcomed = defaults.bool(forKey: "welcomed")
        hidesPasteHint = defaults.bool(forKey: "hidesPasteHint")
        asksBeforePasswords = defaults.bool(forKey: "asksBeforePasswords")
    }

    private static func shortcut(_ key: String, in defaults: UserDefaults) -> Shortcut? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Shortcut.self, from: $0) }
    }
    private func store(_ shortcut: Shortcut, _ key: String) {
        defaults.set(try? JSONEncoder().encode(shortcut), forKey: key)
    }
}
