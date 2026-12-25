import Foundation

/// Somewhere safe for password contents, apart from the other items.
public protocol SecretStore: AnyObject {
    func set(_ secret: String, for id: UUID) throws
    func get(_ id: UUID) throws -> String
    /// Deleting something that is not there is not an error.
    func delete(_ id: UUID) throws
}

/// Keeps nothing after it is gone. For tests and pictures.
public final class MemorySecretStore: SecretStore {
    public struct NotFound: Error {}

    public private(set) var secrets: [UUID: String] = [:]
    /// When set, every call fails with it.
    public var failure: Error?

    public init() {}

    public func set(_ secret: String, for id: UUID) throws {
        if let failure { throw failure }
        secrets[id] = secret
    }
    public func get(_ id: UUID) throws -> String {
        if let failure { throw failure }
        guard let secret = secrets[id] else { throw NotFound() }
        return secret
    }
    public func delete(_ id: UUID) throws {
        if let failure { throw failure }
        secrets[id] = nil
    }
}
