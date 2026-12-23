import Combine
import Foundation

public final class AppSettings: ObservableObject {
    private let defaults: UserDefaults

    @Published public var openShortcut: Shortcut { didSet { store(openShortcut, "openShortcut") } }
    @Published public var saveShortcut: Shortcut { didSet { store(saveShortcut, "saveShortcut") } }
    /// First launch has been seen.
    @Published public var welcomed: Bool { didSet { defaults.set(welcomed, forKey: "welcomed") } }

    /// The reminder about one-step pasting in the dropdown was closed.
    @Published public var hidesPasteHint: Bool { didSet { defaults.set(hidesPasteHint, forKey: "hidesPasteHint") } }

    public init(defaults: UserDefaults) {
        self.defaults = defaults
        func read(_ key: String, _ fallback: Shortcut) -> Shortcut {
            defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Shortcut.self, from: $0) } ?? fallback
        }
        openShortcut = read("openShortcut", .openDefault)
        saveShortcut = read("saveShortcut", .saveDefault)
        welcomed = defaults.bool(forKey: "welcomed")
        hidesPasteHint = defaults.bool(forKey: "hidesPasteHint")
    }

    private func store(_ value: Shortcut, _ key: String) { defaults.set(try? JSONEncoder().encode(value), forKey: key) }
}
