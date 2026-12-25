import Foundation

public enum Guess {
    private static let commandStart = #"^(git|npm|docker|ssh|tsh|curl|cd|kubectl|brew)\s"#
    private static let secretName = #"(?i)pass(word|code|phrase)|secret|token|\bpwd\b|\bpin\b|api[ _-]?key"#

    /// Link, command or text. Never "password", because only the user knows that.
    public static func type(of text: String) -> ItemType {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.hasPrefix("http://") || text.hasPrefix("https://") { return .link }
        return matches(text, commandStart) ? .command : .text
    }

    public static func soundsSecret(_ name: String) -> Bool { matches(name, secretName) }

    private static func matches(_ text: String, _ pattern: String) -> Bool {
        text.range(of: pattern, options: .regularExpression) != nil
    }
}
