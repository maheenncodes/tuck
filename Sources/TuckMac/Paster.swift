import AppKit
import TuckCore

/// Puts an item on the clipboard and, when allowed, presses ⌘V and puts the user's own copy back.
public final class Paster {
    /// Everything on the clipboard: each item, in each of its formats.
    private typealias Contents = [[(type: NSPasteboard.PasteboardType, data: Data)]]

    /// What the user had copied, waiting to be put back.
    private struct UserCopy {
        var contents: Contents
        /// It must not reach the user's other devices.
        let staysOnThisMac: Bool
        /// The clipboard's change count after pasting. A different one means that the user copied something newer.
        var changeCount: Int
        /// A private item that Tuck copied earlier.
        let isCopiedPassword: Bool
    }

    /// Time for the other app to read the clipboard.
    public static let restoreDelay: TimeInterval = 1
    /// How long a copied password stays on the clipboard.
    public static let passwordTime: TimeInterval = 90

    private let clipboard: NSPasteboard
    private let pressPaste: () -> Void
    private let later: (TimeInterval, @escaping () -> Void) -> Void
    private var userCopy: UserCopy?
    /// The change count when Tuck itself last left something on the clipboard.
    private var ownChangeCount: Int?
    /// The password that Tuck last left on the clipboard.
    private var copiedPassword: (id: UUID, changeCount: Int)?
    /// Replaced in tests, because macOS does not tell afterwards which options were used.
    var clear: (NSPasteboard, NSPasteboard.ContentsOptions) -> Void = { $0.prepareForNewContents(with: $1) }

    public init(
        clipboard: NSPasteboard = .general, pressPaste: @escaping () -> Void = Keyboard.pressPaste,
        later: @escaping (TimeInterval, @escaping () -> Void) -> Void = { delay, work in
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
        }
    ) {
        self.clipboard = clipboard
        self.pressPaste = pressPaste
        self.later = later
    }

    /// Leaves the item on the clipboard for the user's own ⌘V.
    public func copy(_ text: String, isPassword: Bool) {
        userCopy = nil
        write(text, isPassword: isPassword, isTemporary: false)
        ownChangeCount = clipboard.changeCount
        guard isPassword else {
            copiedPassword = nil
            return
        }
        let id = UUID()
        copiedPassword = (id, clipboard.changeCount)
        later(Self.passwordTime) { [weak self] in
            // A password copied after this one has its own time.
            if self?.copiedPassword?.id == id { self?.forgetPassword() }
        }
    }

    public func paste(_ text: String, isPassword: Bool) {
        var before = currentUserCopy()
        write(text, isPassword: isPassword, isTemporary: true)
        before.changeCount = clipboard.changeCount
        userCopy = before
        pressPaste()
        later(Self.restoreDelay) { [weak self] in
            // A second paste has its own restore coming.
            if self?.userCopy?.changeCount == before.changeCount { self?.putBack() }
        }
    }

    /// Before quitting: leaves the user's own copy on the clipboard, and no password.
    public func finish() {
        putBack()
        forgetPassword()
    }

    /// Takes the copied password off the clipboard, unless the user has copied something newer.
    private func forgetPassword() {
        if userCopy?.isCopiedPassword == true { userCopy?.contents = [] }
        if clipboard.changeCount == copiedPassword?.changeCount { clear(clipboard, []) }
        copiedPassword = nil
    }

    /// Puts the user's copy back, if it is still waiting.
    private func putBack() {
        guard let copy = userCopy else { return }
        userCopy = nil
        guard clipboard.changeCount == copy.changeCount else { return }
        clear(clipboard, copy.staysOnThisMac ? .currentHostOnly : [])
        clipboard.writeObjects(
            copy.contents.map { formats in
                let item = NSPasteboardItem()
                for format in formats { item.setData(format.data, forType: format.type) }
                return item
            })
        if copy.staysOnThisMac { ownChangeCount = clipboard.changeCount }
        if copy.isCopiedPassword { copiedPassword?.changeCount = clipboard.changeCount }
    }

    private func currentUserCopy() -> UserCopy {
        // During a second quick paste the clipboard holds the first item, not the user's copy.
        if let userCopy, userCopy.changeCount == clipboard.changeCount { return userCopy }
        let contents: Contents = (clipboard.pasteboardItems ?? []).map { item in
            item.types.compactMap { type in item.data(forType: type).map { (type, $0) } }
        }
        return UserCopy(
            contents: contents.filter { !$0.isEmpty },
            staysOnThisMac: clipboard.isMarkedAsPassword || clipboard.changeCount == ownChangeCount,
            changeCount: clipboard.changeCount,
            isCopiedPassword: clipboard.changeCount == copiedPassword?.changeCount)
    }

    private func write(_ text: String, isPassword: Bool, isTemporary: Bool) {
        let item = NSPasteboardItem()
        item.setString(PasteRules.readyToPaste(text), forType: .string)
        if isPassword { item.setString("", forType: .concealed) }
        if isTemporary { item.setString("", forType: .transient) }
        clear(clipboard, .currentHostOnly)
        clipboard.writeObjects([item])
    }
}
