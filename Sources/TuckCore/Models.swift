import Foundation

public enum StringType: String, Codable, CaseIterable, Sendable {
    case url
    case command = "cmd"
    case password = "pw"
    case text = "txt"

    public var label: String {
        switch self {
        case .url: return "Link"
        case .command: return "Command"
        case .password: return "Password"
        case .text: return "Text"
        }
    }
}

/// A string the user chose to keep. For passwords `body` is always nil:
/// the content is only in the Keychain.
public struct SavedString: Identifiable, Equatable, Codable, Sendable {
    public let id: UUID
    public var name: String
    public var type: StringType
    public private(set) var body: String?

    public init(id: UUID = UUID(), name: String, type: StringType, body: String?) {
        self.id = id
        self.name = name
        self.type = type
        self.body = type == .password ? nil : body
    }
}

public enum Guess {
    private static let commandStart = try! NSRegularExpression(
        pattern: #"^(git|npm|docker|ssh|tsh|curl|cd|kubectl|brew)\s"#)
    private static let secretName = try! NSRegularExpression(
        pattern: #"pass(word|code|phrase)|secret|token|\bpwd\b|\bpin\b|api[ _-]?key"#, options: .caseInsensitive)

    private static func matches(_ regex: NSRegularExpression, _ text: String) -> Bool {
        regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
    }

    /// Link, command or text. Never guesses "password" from content.
    public static func type(of text: String) -> StringType {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.hasPrefix("http://") || t.hasPrefix("https://") { return .url }
        return matches(commandStart, t) ? .command : .text
    }

    /// True when a name suggests that the string is a secret.
    public static func soundsSecret(_ name: String) -> Bool { matches(secretName, name) }
}

public enum Display {
    public static let dots = "••••••••••"

    /// One short line for a list row.
    public static func oneLine(_ text: String) -> String {
        text.prefix(300).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
