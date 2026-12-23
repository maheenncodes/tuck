import Foundation

public struct Shortcut: Codable, Equatable, Hashable, Sendable {
    public struct Modifiers: OptionSet, Codable, Hashable, Sendable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let control = Modifiers(rawValue: 1)
        public static let option = Modifiers(rawValue: 2)
        public static let command = Modifiers(rawValue: 4)
        public static let shift = Modifiers(rawValue: 8)
    }

    public var keyCode: UInt16
    public var modifiers: Modifiers
    /// The letter or digit printed on the key when it was chosen.
    public var key: String

    public init(keyCode: UInt16, modifiers: Modifiers, key: String) {
        self.keyCode = keyCode
        self.modifiers = modifiers
        self.key = key.uppercased()
    }

    public var label: String {
        (modifiers.contains(.control) ? "⌃" : "") + (modifiers.contains(.option) ? "⌥" : "")
            + (modifiers.contains(.command) ? "⌘" : "") + (modifiers.contains(.shift) ? "⇧" : "") + key
    }

    public static let openDefault = Shortcut(keyCode: 9, modifiers: [.command, .shift], key: "V")
    public static let saveDefault = Shortcut(keyCode: 1, modifiers: [.command, .shift], key: "S")
    /// Why this combination cannot be used, or nil if it can.
    public func problem(other: Shortcut) -> String? {
        if modifiers.isDisjoint(with: [.command, .option, .control]) {
            return "Include ⌘, ⌥ or ⌃ in the shortcut."
        }
        if modifiers == .command {
            return ["V", "C"].contains(key)
                ? "\(label) stays as normal copy and paste. Try another."
                : "\(label) is used inside other apps. Add ⇧, ⌥ or ⌃."
        }
        if keyCode == other.keyCode, modifiers == other.modifiers { return "\(label) is already your other shortcut." }
        return nil
    }
}
