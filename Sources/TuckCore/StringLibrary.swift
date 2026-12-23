import Combine
import Foundation

/// The saved strings. Everything except password contents is in one local JSON file.
public final class StringLibrary: ObservableObject {
    private struct File: Codable {
        var version = 1
        var strings: [SavedString] = []
        /// Keychain items that still have to go: deleted passwords (kept while Undo is offered) and
        /// passwords that became normal text.
        var pendingDeletes: [UUID] = []
    }
    public struct Deleted: Equatable {
        public let item: SavedString
        let index: Int
    }

    @Published public private(set) var items: [SavedString] = []
    /// Set when the file could not be read at launch. The unreadable file is kept.
    public private(set) var loadProblem: String?
    private var pendingDeletes: [UUID] = []
    private let url: URL
    private let secrets: SecretStore

    public init(directory: URL, secrets: SecretStore) {
        url = directory.appendingPathComponent("strings.json")
        self.secrets = secrets
        load()
        finishDeletes()
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let file = try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
            items = file.strings
            pendingDeletes = file.pendingDeletes
        } catch {
            let aside = url.deletingLastPathComponent()
                .appendingPathComponent("strings-unreadable-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: url, to: aside)
            loadProblem = "Your saved strings could not be read. The old file was kept."
        }
    }

    /// Writes first and changes memory only if that worked, so the list never shows something unsaved.
    private func commit(_ strings: [SavedString], pending: [UUID]? = nil) throws {
        let fm = FileManager.default
        let pending = pending ?? pendingDeletes
        try fm.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
            attributes: [.posixPermissions: 0o700])
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try encoder.encode(File(strings: strings, pendingDeletes: pending)).write(to: url, options: .atomic)
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        pendingDeletes = pending
        items = strings
    }

    @discardableResult
    public func add(name: String, text: String, type: StringType) throws -> SavedString {
        let item = SavedString(name: name, type: type, body: text)
        if type == .password { try secrets.set(text, for: item.id) }
        do { try commit(items + [item]) } catch {
            if type == .password { try? secrets.delete(item.id) }
            throw error
        }
        return item
    }

    /// `text` nil keeps the current content, so a password can be renamed without being read.
    public func update(id: UUID, name: String, text: String?, type: StringType) throws {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return }
        let old = items[i]
        let content = try text ?? (type == .password && old.type == .password ? nil : self.text(of: old))
        var next = items
        next[i] = SavedString(id: id, name: name, type: type, body: content)
        if type == .password {
            if let content { try secrets.set(content, for: id) }
            // The item is in use again, so an earlier removal that failed must not be retried.
            try commit(next, pending: pendingDeletes.filter { $0 != id })
        } else {
            try commit(next, pending: old.type == .password ? pendingDeletes + [id] : nil)
            if old.type == .password { removeSecrets { $0 == id } }
        }
    }

    public func text(of item: SavedString) throws -> String {
        try item.type == .password ? secrets.get(item.id) : item.body ?? ""
    }

    /// Takes the string off the list. A password's Keychain item stays until `finishDeletes`, so Undo can work.
    public func delete(id: UUID) throws -> Deleted? {
        guard let i = items.firstIndex(where: { $0.id == id }) else { return nil }
        var next = items
        let item = next.remove(at: i)
        try commit(next, pending: item.type == .password ? pendingDeletes + [id] : nil)
        return Deleted(item: item, index: i)
    }

    public func restore(_ deleted: Deleted) throws {
        guard !items.contains(where: { $0.id == deleted.item.id }) else { return }
        var next = items
        next.insert(deleted.item, at: min(deleted.index, next.count))
        try commit(
            next, pending: deleted.item.type == .password ? pendingDeletes.filter { $0 != deleted.item.id } : nil)
    }

    /// Removes the Keychain items of deleted passwords. Runs when Undo goes away, at launch and on quit.
    public func finishDeletes() { removeSecrets { _ in true } }

    /// An item that cannot be removed stays listed and is tried again later.
    private func removeSecrets(where matches: (UUID) -> Bool) {
        guard pendingDeletes.contains(where: matches) else { return }
        let left = pendingDeletes.filter { id in
            guard matches(id) else { return true }
            do {
                try secrets.delete(id)
                return false
            } catch { return true }
        }
        try? commit(items, pending: left)
    }
}
