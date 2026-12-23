import Combine
import CoreGraphics
import Foundation

public struct Row: Identifiable, Equatable {
    public let item: SavedString
    public let index: Int
    public var id: UUID { item.id }
    /// What the list shows. Passwords are always dots.
    public var preview: String { item.type == .password ? Display.dots : Display.oneLine(item.body ?? "") }
    /// 1 to 9 for the first nine rows, nil after that.
    public var digit: Int? { index < 9 ? index + 1 : nil }
}

public struct KeyPress: Equatable {
    public enum Key: Equatable {
        case up, down, enter, escape, delete
        case character(String)
    }
    public var key: Key
    public var command, shift, option, isRepeat: Bool
    public init(_ key: Key, command: Bool = false, shift: Bool = false, option: Bool = false, isRepeat: Bool = false) {
        self.key = key
        self.command = command
        self.shift = shift
        self.option = option
        self.isRepeat = isRepeat
    }
}

public struct Toast: Equatable {
    public var text: String
    public var undo: StringLibrary.Deleted?
    public init(_ text: String, undo: StringLibrary.Deleted? = nil) {
        self.text = text
        self.undo = undo
    }
}

/// Everything the dropdown does, without any drawing.
public final class DropdownModel: ObservableObject {
    @Published public var query = "" {
        didSet {
            guard query != oldValue else { return }
            selectedID = nil
            setToast(nil)
            revealRequests += 1
        }
    }
    @Published public private(set) var selectedID: UUID?
    @Published public private(set) var toast: Toast?
    /// Goes up when the search field should take keyboard focus back.
    @Published public private(set) var focusRequests = 0
    /// Goes up when the highlighted row should be scrolled into view.
    @Published public private(set) var revealRequests = 0

    public var onChoose: (SavedString) -> Void = { _ in }
    public var onAdd: (_ name: String) -> Void = { _ in }
    public var onEdit: (SavedString) -> Void = { _ in }
    public var onClose: () -> Void = {}

    private let library: StringLibrary
    private var pointer: CGPoint?
    private var watching: AnyCancellable?

    public init(library: StringLibrary) {
        self.library = library
        watching = library.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }
    }

    // MARK: What is shown

    public var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    public var rows: [Row] {
        Search.saved(library.items, query: query).enumerated().map { Row(item: $0.element, index: $0.offset) }
    }
    /// The highlighted row. Tracked by identity, so a list that changes underneath cannot swap it.
    public var selected: Row? {
        let rows = rows
        return rows.first { $0.id == selectedID } ?? rows.first
    }
    public var isFirstUse: Bool { library.items.isEmpty && trimmedQuery.isEmpty }
    public var showsNoMatch: Bool { rows.isEmpty && !trimmedQuery.isEmpty }

    // MARK: Opening and selecting

    /// The search goes in before the selection, because changing the search resets the highlight.
    public func opened(pointer: CGPoint, query text: String = "", select id: UUID? = nil, toast: String? = nil) {
        query = text
        selectedID = id
        self.pointer = pointer
        setToast(toast.map { Toast($0) })
        refocus()
    }

    /// Undo ends when the dropdown closes.
    public func closed() { setToast(nil) }

    /// A row that slid under a pointer that has not moved must not take the highlight.
    public func pointerMoved(to point: CGPoint, over id: UUID) {
        let moved = pointer != nil && pointer != point
        pointer = point
        if moved, selectedID != id { selectedID = id }
    }

    private func refocus() {
        focusRequests += 1
        revealRequests += 1
    }
    private func setToast(_ new: Toast?) {
        if toast?.undo != nil, new?.undo != toast?.undo { library.finishDeletes() }
        if toast != new { toast = new }
    }
    private func attempt(_ work: () throws -> Void) {
        do { try work() } catch { setToast(Toast(error.localizedDescription)) }
    }
    private func move(_ step: Int) {
        let rows = rows
        guard let current = selected else { return }
        selectedID = rows[(current.index + step + rows.count) % rows.count].id
        refocus()
    }

    // MARK: Actions

    public func delete(_ item: SavedString) {
        let index = rows.first { $0.id == item.id }?.index ?? 0
        setToast(nil)  // Finishes the earlier delete first, so it cannot take this one's Keychain item with it.
        attempt {
            guard let deleted = try library.delete(id: item.id) else { return }
            setToast(Toast("Deleted " + item.name, undo: deleted))
        }
        let left = rows
        selectedID = left.isEmpty ? nil : left[min(index, left.count - 1)].id
        refocus()
    }

    public func undo() {
        guard let deleted = toast?.undo else { return }
        attempt {
            try library.restore(deleted)
            selectedID = deleted.item.id
            setToast(nil)
        }
        refocus()
    }

    /// Handles a key wherever keyboard focus is in the panel. False means the focused field gets it.
    public func handle(_ press: KeyPress) -> Bool {
        switch press.key {
        case .up where !press.command:
            move(-1)
            return true
        case .down where !press.command:
            move(1)
            return true
        case .enter:
            if press.isRepeat { return true }
            if let row = selected { onChoose(row.item) } else { onAdd(trimmedQuery) }
            return true
        case .escape:
            onClose()
            return true
        case .delete:
            guard press.command, query.isEmpty, let item = selected?.item else { return false }
            if !press.isRepeat { delete(item) }
            return true
        case .character(let c):
            guard press.command, !press.shift, !press.option else { return false }
            if let n = Int(c), (1...9).contains(n) {
                let rows = rows
                if n <= rows.count, !press.isRepeat { onChoose(rows[n - 1].item) }
                return true
            }
            if c == "e" {
                if let item = selected?.item, !press.isRepeat { onEdit(item) }
                return true
            }
            if c == "z", toast?.undo != nil {
                undo()
                return true
            }
            return false
        default: return false
        }
    }
}
