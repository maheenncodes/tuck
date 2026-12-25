import Foundation

public enum Search {
    /// The items that match, best first. Passwords have no `body`, so they are found by name only.
    public static func find(_ query: String, in items: [SavedItem]) -> [SavedItem] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return items }
        let ranked = items.compactMap { item in rank(item, query).map { (rank: $0, item: item) } }
        // Going rank by rank keeps the saved order inside each one.
        return (0...3).flatMap { rank in ranked.filter { $0.rank == rank }.map(\.item) }
    }

    /// 0 is best. Nil means no match.
    private static func rank(_ item: SavedItem, _ query: String) -> Int? {
        guard contains(item.name, query) else { return contains(item.body ?? "", query) ? 3 : nil }
        if contains(item.name, query, at: .anchored) { return 0 }
        return contains(item.name, " " + query) ? 1 : 2
    }

    private static func contains(_ text: String, _ query: String, at place: String.CompareOptions = []) -> Bool {
        text.range(of: query, options: [.caseInsensitive, .diacriticInsensitive, place]) != nil
    }
}
