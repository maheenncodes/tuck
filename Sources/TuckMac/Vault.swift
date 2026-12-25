import CryptoKit
import Foundation
import TuckCore

public enum VaultError: LocalizedError {
    case cannotOpen
    public var errorDescription: String? { "Tuck can’t open this private item. Edit it and type the text again." }
}

/// Keeps private items in a file of Tuck's own, locked with a key from this Mac's security chip.
/// The key works only on this Mac, so a copy of the file is of no use anywhere else.
public final class Vault: SecretStore {
    /// The names are in saved files, so they must not change.
    private struct File: Codable {
        var version = 1
        /// Not the key itself, which never leaves the chip. Only that chip can use this.
        let key: Data
        var items: [String: Locked] = [:]
    }
    private struct Locked: Codable {
        let sender: Data
        let text: Data
    }
    private typealias Key = SecureEnclave.P256.KeyAgreement.PrivateKey

    private static let method = HPKE.Ciphersuite.P256_SHA256_AES_GCM_256
    private static let purpose = Data("Tuck private item".utf8)
    private let file: URL

    /// Some older Intel Macs have no security chip.
    public static var isAvailable: Bool { SecureEnclave.isAvailable }

    public init(folder: URL) { file = folder.appendingPathComponent("private-items.json") }

    public func set(_ secret: String, for id: UUID) throws {
        var (contents, key) = try usableFile()
        var sender = try HPKE.Sender(recipientKey: key.publicKey, ciphersuite: Self.method, info: Self.purpose)
        // The id is part of the lock, so the texts of two items cannot be swapped.
        let text = try sender.seal(Data(secret.utf8), authenticating: Data(id.uuidString.utf8))
        contents.items[id.uuidString] = Locked(sender: sender.encapsulatedKey, text: text)
        try write(contents)
    }

    public func get(_ id: UUID) throws -> String {
        do {
            guard let contents = try read(), let locked = contents.items[id.uuidString] else {
                throw VaultError.cannotOpen
            }
            var recipient = try HPKE.Recipient(
                privateKey: Key(dataRepresentation: contents.key), ciphersuite: Self.method, info: Self.purpose,
                encapsulatedKey: locked.sender)
            let text = try recipient.open(locked.text, authenticating: Data(id.uuidString.utf8))
            return String(decoding: text, as: UTF8.self)
        } catch { throw VaultError.cannotOpen }
    }

    public func delete(_ id: UUID) throws {
        guard var contents = try read(), contents.items.removeValue(forKey: id.uuidString) != nil else { return }
        try write(contents)
    }

    // MARK: The file

    private func read() throws -> File? {
        guard FileManager.default.fileExists(atPath: file.path) else { return nil }
        return try JSONDecoder().decode(File.self, from: Data(contentsOf: file))
    }

    /// A damaged file, or one from another Mac, is kept and a new one is started.
    private func usableFile() throws -> (File, Key) {
        if FileManager.default.fileExists(atPath: file.path) {
            if let contents = try? read(), let key = try? Key(dataRepresentation: contents.key) {
                return (contents, key)
            }
            try PrivateFile.setAside(file)
        }
        let key = try Key()
        return (File(key: key.dataRepresentation), key)
    }

    private func write(_ contents: File) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try PrivateFile.write(encoder.encode(contents), to: file)
    }
}
