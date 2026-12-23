import Foundation

public enum Search {
    private static let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    private static func contains(_ text: String, _ query: String) -> Bool {
        text.range(of: query, options: options) != nil
    }

    /// 0 name starts with it, 1 a later word starts with it, 2 elsewhere in the name, 3 content only.
    static func rank(_ item: SavedString, _ query: String) -> Int {
        if item.name.range(of: query, options: options.union(.anchored)) != nil { return 0 }
        if contains(item.name, " " + query) { return 1 }
        return contains(item.name, query) ? 2 : 3
    }

    /// Finds by name or content. A password has no `body`, so it is found by name only.
    public static func saved(_ items: [SavedString], query: String) -> [SavedString] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return items }
        return
            items
            .filter { contains($0.name, q) || contains($0.body ?? "", q) }
            .enumerated()
            .map { (rank($0.element, q), $0.offset, $0.element) }
            .sorted { ($0.0, $0.1) < ($1.0, $1.1) }
            .map(\.2)
    }
}
