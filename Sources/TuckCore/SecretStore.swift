import Foundation
import Security

public protocol SecretStore: AnyObject {
    func set(_ secret: String, for id: UUID) throws
    func get(_ id: UUID) throws -> String
    func delete(_ id: UUID) throws
}

public struct SecretError: LocalizedError, Equatable {
    public let status: OSStatus
    public init(status: OSStatus) { self.status = status }
    public var errorDescription: String? {
        switch status {
        case errSecItemNotFound: return "That password is no longer in your Keychain."
        case errSecUserCanceled, errSecAuthFailed, errSecInteractionNotAllowed:
            return "macOS did not allow access to that password."
        default: return "Keychain could not do that (error \(status))."
        }
    }
}

/// Generic password items under this app's own service name, one per saved password.
/// Every call names the service and one id the app made itself, and nothing here lists
/// or searches the Keychain, so items from other apps are never read.
public final class KeychainSecretStore: SecretStore {
    public static let appService = "io.github.maheenncodes.tuck.saved-password"
    private let service: String
    public init(service: String = KeychainSecretStore.appService) { self.service = service }

    private func query(_ id: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: id.uuidString,
            kSecAttrSynchronizable as String: false,
        ]
    }

    private func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw SecretError(status: status) }
    }

    public func set(_ secret: String, for id: UUID) throws {
        let data = Data(secret.utf8)
        let status = SecItemUpdate(query(id) as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        guard status == errSecItemNotFound else { return try check(status) }
        var add = query(id)
        add[kSecValueData as String] = data
        add[kSecAttrLabel as String] = "Tuck saved password"
        try check(SecItemAdd(add as CFDictionary, nil))
    }

    public func get(_ id: UUID) throws -> String {
        var q = query(id)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        try check(SecItemCopyMatching(q as CFDictionary, &out))
        guard let data = out as? Data, let text = String(data: data, encoding: .utf8) else {
            throw SecretError(status: errSecDecode)
        }
        return text
    }

    public func delete(_ id: UUID) throws {
        let status = SecItemDelete(query(id) as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }
}

/// For tests only.
public final class MemorySecretStore: SecretStore {
    public private(set) var secrets: [UUID: String] = [:]
    public var failure: SecretError?
    public init() {}
    public func set(_ secret: String, for id: UUID) throws {
        if let failure { throw failure }
        secrets[id] = secret
    }
    public func get(_ id: UUID) throws -> String {
        if let failure { throw failure }
        guard let s = secrets[id] else { throw SecretError(status: errSecItemNotFound) }
        return s
    }
    public func delete(_ id: UUID) throws {
        if let failure { throw failure }
        secrets[id] = nil
    }
}
