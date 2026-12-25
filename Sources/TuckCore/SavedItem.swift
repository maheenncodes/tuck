import Foundation

/// The raw values are in saved files, so they must not change.
public enum ItemType: String, Codable {
    case link
    case command
    case password
    case text

    public var label: String {
        switch self {
        case .link: "Link"
        case .command: "Command"
        case .password: "Private"
        case .text: "Text"
        }
    }
}

/// An item the user chose to keep. A password has no `body` here: its content is only in the secret store.
public struct SavedItem: Identifiable, Equatable, Codable {
    public static let dots = "••••••••••"

    public let id: UUID
    public let name: String
    public let type: ItemType
    public let body: String?

    public init(id: UUID = UUID(), name: String, type: ItemType, body: String?) {
        self.id = id
        self.name = name
        self.type = type
        self.body = type == .password ? nil : body
    }

    /// The second line of its row: its content on one line, or dots for a password.
    public var preview: String {
        guard let body else { return Self.dots }
        return body.prefix(300).split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
