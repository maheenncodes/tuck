import Combine
import Foundation

/// The saved items, kept in one JSON file. Password contents go to the secret store instead.
public final class Library: ObservableObject {
    /// What Undo needs to put an item back.
    public struct Deleted: Equatable {
        public let item: SavedItem
        let index: Int
    }

    /// The names are in saved files, so they must not change.
    private struct File: Codable {
        var version = 1
        var items: [SavedItem] = []
        /// Passwords still to be removed from the secret store. Being in the file, they survive a crash.
        var pendingDeletes: [UUID] = []
    }

    @Published public private(set) var items: [SavedItem] = []
    /// Set when the file could not be read. That file is kept.
    public private(set) var loadProblem: String?
    private var pendingDeletes: [UUID] = []
    private let file: URL
    private let secrets: SecretStore

    public init(folder: URL, secrets: SecretStore) {
        file = folder.appendingPathComponent("saved-items.json")
        self.secrets = secrets
        load()
        finishDeletes()
    }

    // MARK: Using the items

    /// The full text, which for a password comes from the secret store.
    public func text(of item: SavedItem) throws -> String {
        try item.type == .password ? secrets.get(item.id) : item.body ?? ""
    }

    @discardableResult
    public func add(name: String, text: String, type: ItemType) throws -> SavedItem {
        let item = SavedItem(name: name, type: type, body: text)
        guard type == .password else {
            try save(items + [item])
            return item
        }
        try secrets.set(text, for: item.id)
        do { try save(items + [item]) } catch {
            try? secrets.delete(item.id)
            throw error
        }
        return item
    }

    /// Without `text` the content stays the same. A password that stays a password is then not even read.
    public func update(id: UUID, name: String, text: String?, type: ItemType) throws {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let wasPassword = items[index].type == .password
        let text = try text ?? (wasPassword && type == .password ? nil : self.text(of: items[index]))
        var changed = items
        changed[index] = SavedItem(id: id, name: name, type: type, body: text)

        if type == .password {
            if let text { try secrets.set(text, for: id) }
            try save(changed, pendingDeletes: pendingDeletes.filter { $0 != id })
        } else if wasPassword {
            try save(changed, pendingDeletes: pendingDeletes + [id])
            finishDeletes(only: id)
        } else {
            try save(changed)
        }
    }

    // MARK: Deleting and undoing

    /// A password stays in the secret store until `finishDeletes`, so that Undo can bring it back.
    public func delete(id: UUID) throws -> Deleted? {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return nil }
        var left = items
        let item = left.remove(at: index)
        try save(left, pendingDeletes: item.type == .password ? pendingDeletes + [id] : pendingDeletes)
        return Deleted(item: item, index: index)
    }

    public func restore(_ deleted: Deleted) throws {
        let item = deleted.item
        guard !items.contains(where: { $0.id == item.id }) else { return }
        var restored = items
        restored.insert(item, at: min(deleted.index, items.count))
        // Text that used to be a password may still have an old secret to remove, so only passwords are kept.
        let pending = item.type == .password ? pendingDeletes.filter { $0 != item.id } : pendingDeletes
        try save(restored, pendingDeletes: pending)
    }

    /// Removes deleted passwords for good. One that cannot be removed is tried again next time.
    public func finishDeletes(only id: UUID? = nil) {
        let left = pendingDeletes.filter { pending in
            if let id, id != pending { return true }
            do { try secrets.delete(pending) } catch { return true }
            return false
        }
        if left != pendingDeletes { try? save(items, pendingDeletes: left) }
    }

    // MARK: The file

    private func load() {
        guard FileManager.default.fileExists(atPath: file.path) else { return }
        do {
            let saved = try JSONDecoder().decode(File.self, from: Data(contentsOf: file))
            items = saved.items
            pendingDeletes = saved.pendingDeletes
        } catch {
            try? PrivateFile.setAside(file)
            loadProblem = "Your saved items could not be read. The old file was kept."
        }
    }

    /// Writes the file first and changes `items` only if that worked, so the list never shows something unsaved.
    private func save(_ items: [SavedItem], pendingDeletes: [UUID]? = nil) throws {
        let pending = pendingDeletes ?? self.pendingDeletes
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        try PrivateFile.write(encoder.encode(File(items: items, pendingDeletes: pending)), to: file)
        self.pendingDeletes = pending
        self.items = items
    }
}
