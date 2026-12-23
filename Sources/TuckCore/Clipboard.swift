import AppKit

/// Labels that clipboard tools agree on (nspasteboard.org).
public enum ClipboardMark {
    public static let concealed = "org.nspasteboard.ConcealedType"
    public static let transient = "org.nspasteboard.TransientType"
    static let secret: Set<String> = [concealed, "com.agilebits.onepassword"]
}

extension NSPasteboard {
    /// The text on the clipboard with all formatting dropped. Nil for files and pictures.
    public var plainText: String? {
        guard !holds("public.file-url") else { return nil }
        if let s = string(forType: .string) { return s }
        guard let rtf = data(forType: .rtf) else { return nil }
        return NSAttributedString(rtf: rtf, documentAttributes: nil)?.string
    }
    /// The app it was copied from marked it as a password.
    public var isMarkedSecret: Bool { ClipboardMark.secret.contains(where: holds) }

    private func holds(_ type: String) -> Bool { types?.contains(.init(type)) == true }
}

/// Puts text on the clipboard as plain text and, when allowed, presses ⌘V.
/// The clipboard is touched only while the user is pasting or copying a string.
public final class Paster {
    private let pasteboard: NSPasteboard
    private let pressPaste: () -> Void
    private let later: (TimeInterval, @escaping () -> Void) -> Void
    /// Time for the other app to read the clipboard before the earlier contents are put back.
    public static let restoreDelay: TimeInterval = 1

    private typealias Snapshot = [[(NSPasteboard.PasteboardType, Data)]]
    private var pending: (count: Int, before: Snapshot, thisMacOnly: Bool)?
    /// The clipboard state in which its contents are a string this app left there.
    private var ownCount: Int?
    /// Replaced in tests, because macOS does not say afterwards which options were used.
    var prepare: (NSPasteboard, NSPasteboard.ContentsOptions) -> Void = { $0.prepareForNewContents(with: $1) }

    public init(
        pasteboard: NSPasteboard, pressPaste: @escaping () -> Void,
        later: @escaping (TimeInterval, @escaping () -> Void) -> Void = {
            DispatchQueue.main.asyncAfter(deadline: .now() + $0, execute: $1)
        }
    ) {
        self.pasteboard = pasteboard
        self.pressPaste = pressPaste
        self.later = later
    }

    /// Whether ⌘V would reach another app. Just after Settings closes, this app can still be the one in front.
    public static func canPaste(into app: pid_t?, own: pid_t = getpid()) -> Bool { app != nil && app != own }

    /// The text is cut at the first line break in the blank space at its end, because in a terminal
    /// that line break would run the command, even with spaces after it.
    public static func pasteable(_ text: String) -> String {
        let blank = text.lastIndex { !$0.isWhitespace }.map(text.index(after:)) ?? text.startIndex
        return String(text[..<(text[blank...].firstIndex(where: \.isNewline) ?? text.endIndex)])
    }

    private func write(_ text: String, secret: Bool, temporary: Bool) {
        // Every string stays off Universal Clipboard. A password is also marked so that clipboard tools skip it.
        prepare(pasteboard, .currentHostOnly)
        let item = NSPasteboardItem()
        item.setString(Self.pasteable(text), forType: .string)
        if secret { item.setString("", forType: .init(ClipboardMark.concealed)) }
        if temporary { item.setString("", forType: .init(ClipboardMark.transient)) }
        pasteboard.writeObjects([item])
    }

    /// Copy-only mode: the string stays on the clipboard for the user's own ⌘V.
    public func copy(_ text: String, secret: Bool) {
        pending = nil
        write(text, secret: secret, temporary: false)
        ownCount = pasteboard.changeCount
    }

    /// Pastes, then puts back whatever was on the clipboard, in every format it had.
    public func paste(_ text: String, secret: Bool) {
        let (before, thisMacOnly): (Snapshot, Bool)
        if let p = pending, p.count == pasteboard.changeCount {
            (before, thisMacOnly) = (p.before, p.thisMacOnly)
        }  // A second paste within a second.
        else {
            (before, thisMacOnly) = (snapshot(), pasteboard.isMarkedSecret || pasteboard.changeCount == ownCount)
        }
        write(text, secret: secret, temporary: true)
        let count = pasteboard.changeCount
        pending = (count, before, thisMacOnly)
        pressPaste()
        later(Self.restoreDelay) { [weak self] in self?.restore(count) }
    }

    /// Finishes a restore that is still waiting. Used on quit.
    public func flush() { if let pending { restore(pending.count) } }

    private func restore(_ count: Int) {
        guard let p = pending, p.count == count else { return }
        pending = nil
        guard pasteboard.changeCount == count else { return }  // The user copied something newer.
        prepare(pasteboard, p.thisMacOnly ? .currentHostOnly : [])
        pasteboard.writeObjects(
            p.before.map { types in
                let item = NSPasteboardItem()
                types.forEach { item.setData($0.1, forType: $0.0) }
                return item
            })
        if p.thisMacOnly { ownCount = pasteboard.changeCount }
    }

    private func snapshot() -> Snapshot {
        (pasteboard.pasteboardItems ?? []).map { item in
            item.types.compactMap { type in item.data(forType: type).map { (type, $0) } }
        }
        .filter { !$0.isEmpty }
    }
}
