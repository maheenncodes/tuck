import AppKit

extension NSPasteboard.PasteboardType {
    // Labels that clipboard tools agree on, from nspasteboard.org.
    static let concealed = Self("org.nspasteboard.ConcealedType")
    static let transient = Self("org.nspasteboard.TransientType")
    static let onePassword = Self("com.agilebits.onepassword")
}

extension NSPasteboard {
    /// The words without any styling. Nil for files and pictures.
    public var plainText: String? {
        guard !has(.fileURL) else { return nil }
        if let text = string(forType: .string) { return text }
        return data(forType: .rtf).flatMap { NSAttributedString(rtf: $0, documentAttributes: nil)?.string }
    }

    /// The app it was copied from says that it is a password.
    public var isMarkedAsPassword: Bool { has(.concealed) || has(.onePassword) }

    private func has(_ type: PasteboardType) -> Bool { types?.contains(type) == true }
}
