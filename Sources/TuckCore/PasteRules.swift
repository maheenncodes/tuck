public enum PasteRules {
    /// The text without the line break at its end, which would run a command in a terminal.
    /// Spaces after that line break go too. Other spaces stay.
    public static func readyToPaste(_ text: String) -> String {
        let end = text.lastIndex { !$0.isWhitespace }.map(text.index(after:)) ?? text.startIndex
        let lineBreak = text[end...].firstIndex(where: \.isNewline)
        return String(text[..<(lineBreak ?? text.endIndex)])
    }

    /// Whether ⌘V would reach another app. Just after Settings closes, Tuck itself can be in front.
    public static func reachesAnotherApp(_ appInFront: Int32?, tuck: Int32) -> Bool {
        appInFront != nil && appInFront != tuck
    }
}
