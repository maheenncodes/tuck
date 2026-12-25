import Foundation

/// The names and numbers are in saved settings, so they must not change.
public struct Shortcut: Codable, Equatable {
    public struct Modifiers: OptionSet, Codable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let control = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let command = Modifiers(rawValue: 4)
        public static let shift = Modifiers(rawValue: 8)
    }

    public static let openDefault = Shortcut(keyCode: 9, modifiers: [.command, .shift], key: "V")
    public static let saveDefault = Shortcut(keyCode: 1, modifiers: [.command, .shift], key: "S")

    public let keyCode: UInt16
    public let modifiers: Modifiers
    /// The letter or number printed on the key when it was chosen.
    public let key: String

    public init(keyCode: UInt16, modifiers: Modifiers, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key.uppercased()
    }

    public var label: String {
        let symbols: [(Modifiers, String)] = [(.control, "⌃"), (.option, "⌥"), (.command, "⌘"), (.shift, "⇧")]
        return symbols.filter { modifiers.contains($0.0) }.map(\.1).joined() + key
    }

    /// Why it cannot be used, or nil if it can.
    public func problem(other: Shortcut) -> String? {
        if modifiers.isDisjoint(with: [.command, .option, .control]) { return "Include ⌘, ⌥ or ⌃ in the shortcut." }
        if modifiers == .command, ["V", "C"].contains(key) {
            return "\(label) stays as normal copy and paste. Try another."
        }
        if modifiers == .command { return "\(label) is used inside other apps. Add ⇧, ⌥ or ⌃." }
        if keyCode == other.keyCode, modifiers == other.modifiers { return "\(label) is already your other shortcut." }
        return nil
    }
}
