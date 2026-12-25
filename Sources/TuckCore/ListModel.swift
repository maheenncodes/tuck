import Combine
import CoreGraphics
import Foundation

/// Everything the list does, without any drawing.
public final class ListModel: ObservableObject {
    /// What the list asks the rest of the app to do.
    public enum Action: Equatable {
        case choose(SavedItem)
        case add(name: String)
        case edit(SavedItem)
        case close
    }
    /// The line at the bottom of the list.
    public struct Notice: Equatable {
        public let text: String
        public var undo: Library.Deleted?
    }
    /// What a row says for a moment after something happened to its item.
    public struct Mark: Equatable {
        public let id: UUID
        public let text: String
    }
    public enum AfterSaving { case closeList, keepWaiting, nothing }

    @Published public var query = "" {
        didSet {
            guard query != oldValue else { return }
            highlightedID = nil
            show(nil)
            revealCount += 1
            closesByItself = false
        }
    }
    @Published public private(set) var highlightedID: UUID?
    @Published public private(set) var notice: Notice?
    @Published public private(set) var mark: Mark?
    /// Goes up when the search field should take the keyboard back.
    @Published public private(set) var focusCount = 0
    /// Goes up when the highlighted row should be scrolled into view.
    @Published public private(set) var revealCount = 0

    public var onAction: (Action) -> Void = { _ in }

    private let library: Library
    private var pointer = CGPoint.zero
    /// The list was opened only to show what was saved, and nobody has used it since.
    private var closesByItself = false
    private var libraryChanges: AnyCancellable?

    public init(library: Library) {
        self.library = library
        libraryChanges = library.objectWillChange.sink { [weak self] in self?.objectWillChange.send() }
    }

    // MARK: What is shown

    public var results: [SavedItem] { Search.find(query, in: library.items) }
    public var highlighted: SavedItem? {
        let results = results
        return results.first { $0.id == highlightedID } ?? results.first
    }
    public var trimmedQuery: String { query.trimmingCharacters(in: .whitespacesAndNewlines) }
    public var isEmpty: Bool { library.items.isEmpty && trimmedQuery.isEmpty }
    public var foundNothing: Bool { results.isEmpty && !trimmedQuery.isEmpty }

    // MARK: Opening and closing

    public func opened(pointer: CGPoint, query: String = "", highlight id: UUID? = nil) {
        self.pointer = pointer
        self.query = query
        highlightedID = id  // After the query, because a new query resets it.
        endMark()
        show(library.loadProblem.map { Notice(text: $0) })
        refocus()
    }

    /// Undo ends when the list closes.
    public func closed() {
        endMark()
        show(nil)
    }

    // MARK: After saving or copying

    /// Marks the row that was just saved. With `thenClose`, the list closes afterwards unless it is being used.
    public func markSaved(_ id: UUID, thenClose: Bool) {
        mark = Mark(id: id, text: "Saved")
        closesByItself = thenClose
    }

    /// Marks the row that was just copied. The list closes right after.
    public func markCopied(_ id: UUID) {
        highlightedID = id
        mark = Mark(id: id, text: "Copied")
    }

    /// The mark has been up long enough.
    public func savedMarkEnded(pointerIsOnList: Bool) -> AfterSaving {
        mark = nil
        guard closesByItself else { return .nothing }
        return pointerIsOnList ? .keepWaiting : .closeList
    }

    /// Returns true if the list was about to close by itself, and stops that.
    public func keepOpen() -> Bool {
        defer { closesByItself = false }
        return closesByItself
    }

    private func endMark() {
        mark = nil
        closesByItself = false
    }

    // MARK: Highlighting

    /// Rows also slide under a pointer that is resting. That must not move the highlight.
    public func pointerMoved(to point: CGPoint, over id: UUID) {
        guard point != pointer else { return }
        pointer = point
        if highlightedID != id { highlightedID = id }
    }

    private func moveHighlight(by step: Int) {
        let results = results
        guard let index = results.firstIndex(where: { $0.id == highlighted?.id }) else { return }
        highlightedID = results[(index + step + results.count) % results.count].id
        refocus()
    }

    private func refocus() {
        focusCount += 1
        revealCount += 1
    }

    // MARK: Deleting and undoing

    public func delete(_ item: SavedItem) {
        closesByItself = false
        let index = results.firstIndex { $0.id == item.id } ?? 0
        show(nil)  // Finishes the delete before this one. Otherwise this password would go with it.
        do {
            guard let deleted = try library.delete(id: item.id) else { return }
            show(Notice(text: "Deleted " + item.name, undo: deleted))
        } catch { show(Notice(text: error.localizedDescription)) }
        let left = results
        highlightedID = left.isEmpty ? nil : left[min(index, left.count - 1)].id
        refocus()
    }

    public func undo() {
        guard let deleted = notice?.undo else { return }
        closesByItself = false
        do {
            try library.restore(deleted)
            highlightedID = deleted.item.id
            show(nil)
        } catch { show(Notice(text: error.localizedDescription, undo: deleted)) }
        refocus()
    }

    /// When a notice with Undo goes away, the delete becomes final.
    private func show(_ new: Notice?) {
        if let undo = notice?.undo, undo != new?.undo { library.finishDeletes() }
        if notice != new { notice = new }
    }

    // MARK: Keys

    /// Returns false for a key that belongs to the search field.
    public func handle(_ press: KeyPress) -> Bool {
        if !press.isRepeat { closesByItself = false }
        switch press.key {
        case .up where !press.command: moveHighlight(by: -1)
        case .down where !press.command: moveHighlight(by: 1)
        case .escape: onAction(.close)
        case .enter:
            if !press.isRepeat { onAction(highlighted.map { .choose($0) } ?? .add(name: trimmedQuery)) }
        case .delete where press.command && query.isEmpty:
            if !press.isRepeat, let item = highlighted { delete(item) }
        case .character("e") where press.command && !press.otherModifiers:
            if !press.isRepeat, let item = highlighted { onAction(.edit(item)) }
        case .character("z") where press.command && !press.otherModifiers && notice?.undo != nil: undo()
        default: return false
        }
        return true
    }
}
