import Foundation

/// How to allow one-step pasting. macOS 27 renamed the permission, and 27.3 changed how it is given.
public enum PasteGuide: Equatable {
    /// macOS 26 and earlier.
    case accessibility
    /// macOS 27.0 to 27.2: a new name, the same switch.
    case deviceControl
    /// macOS 27.3 and later: the user adds the app, then picks apps or allows all of them.
    case protectionOverride

    public init(_ version: OperatingSystemVersion) {
        switch (version.majorVersion, version.minorVersion) {
        case (..<27, _): self = .accessibility
        case (27, ..<3): self = .deviceControl
        default: self = .protectionOverride
        }
    }
    public static var current: PasteGuide { PasteGuide(ProcessInfo.processInfo.operatingSystemVersion) }

    /// The name in System Settings, under Privacy & Security.
    public var permission: String {
        switch self {
        case .accessibility: return "Accessibility"
        case .deviceControl: return "Device Control and Data Access"
        case .protectionOverride: return "System & App Protection Override"
        }
    }
    /// Shown before macOS asks.
    public var next: String {
        switch self {
        case .accessibility, .deviceControl:
            return
                "macOS asks for your permission and takes you to System Settings, where you switch on Tuck."
        case .protectionOverride:
            return
                "You add Tuck in System Settings, then choose which apps it can paste into."
        }
    }
    public static let why =
        "The macOS warning sounds broad, but Tuck only uses this to paste for you and to open next to your cursor."

    public var title: String { self == .protectionOverride ? "Allow Tuck to paste" : "Switch on Tuck" }
    public var steps: [String] {
        switch self {
        case .accessibility, .deviceControl:
            return [
                "Click Open System Settings in the macOS message.",
                self == .accessibility ? "Switch on Tuck in the list." : "Switch on Tuck under \(permission).",
            ]
        case .protectionOverride:
            return [
                "In System Settings, open Privacy & Security, then \(permission).",
                "Click + and choose Tuck.",
                "Click Choose Apps, pick the apps you paste into, and set each to At Any Time.",
            ]
        }
    }
    /// The other way to finish the last step.
    public var alternative: String? {
        self == .protectionOverride
            ? "To paste into every app instead, click Override System Protections and confirm the five warnings." : nil
    }
}
