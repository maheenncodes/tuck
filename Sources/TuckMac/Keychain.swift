import Foundation
import Security
import TuckCore

public struct KeychainError: LocalizedError, Equatable {
    public let status: OSStatus
    public var errorDescription: String? {
        switch status {
        case errSecItemNotFound: "That private item is no longer in your Keychain."
        case errSecUserCanceled, errSecAuthFailed, errSecInteractionNotAllowed:
            "macOS did not allow access to that private item."
        default: "Keychain could not do that (error \(status))."
        }
    }
}

/// For Macs without a security chip: one Keychain item for each saved password, on this Mac only.
/// macOS then asks for the Mac password after an update of Tuck.
/// Every call names an item that Tuck made. Nothing here lists or searches the Keychain.
public final class Keychain: SecretStore {
    /// Saved passwords are under this name, so it must not change.
    public static let tuckService = "io.github.maheenncodes.tuck.saved-password"
    private let service: String

    public init(service: String = Keychain.tuckService) { self.service = service }

    public func set(_ secret: String, for id: UUID) throws {
        let content = [kSecValueData: Data(secret.utf8)] as CFDictionary
        let status = SecItemUpdate(item(id) as CFDictionary, content)
        guard status == errSecItemNotFound else { return try check(status) }
        let new = item(id).merging([
            kSecValueData: Data(secret.utf8), kSecAttrLabel: "Tuck private item",
        ]) { $1 }
        try check(SecItemAdd(new as CFDictionary, nil))
    }

    public func get(_ id: UUID) throws -> String {
        let query = item(id).merging([kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne]) { $1 }
        var found: CFTypeRef?
        try check(SecItemCopyMatching(query as CFDictionary, &found))
        guard let data = found as? Data, let secret = String(data: data, encoding: .utf8) else {
            throw KeychainError(status: errSecDecode)
        }
        return secret
    }

    public func delete(_ id: UUID) throws {
        let status = SecItemDelete(item(id) as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }

    private func item(_ id: UUID) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: id.uuidString,
            kSecAttrSynchronizable: false,
        ]
    }
    private func check(_ status: OSStatus) throws {
        if status != errSecSuccess { throw KeychainError(status: status) }
    }
}
