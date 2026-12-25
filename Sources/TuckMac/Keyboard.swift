import AppKit
import Carbon.HIToolbox
import TuckCore

public enum Keyboard {
    public static func pressPaste() {
        let source = CGEventSource(stateID: .privateState)
        let key = pasteKey
        for isDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: isDown)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }

    /// The key that means V while ⌘ is held. It is a different one on layouts such as Dvorak.
    private static var pasteKey: UInt16 {
        let usual = UInt16(kVK_ANSI_V)
        func isV(_ key: UInt16) -> Bool { character(key, withCommand: true)?.lowercased() == "v" }
        return isV(usual) ? usual : (0..<128).first(where: isV) ?? usual
    }

    /// What a key types in the current keyboard layout.
    static func character(_ key: UInt16, withCommand: Bool) -> String? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
            let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let layout = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        var deadKeys: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = layout.withUnsafeBytes {
            UCKeyTranslate(
                $0.bindMemory(to: UCKeyboardLayout.self).baseAddress!, key, UInt16(kUCKeyActionDown),
                withCommand ? UInt32(cmdKey >> 8) : 0, UInt32(LMGetKbdType()),
                OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, characters.count, &length, &characters)
        }
        return status == noErr && length > 0 ? String(utf16CodeUnits: characters, count: length) : nil
    }
}

extension KeyPress {
    public init?(_ event: NSEvent) {
        let flags = event.modifierFlags
        let hasCommand = flags.contains(.command)
        let key: Key
        switch Int(event.keyCode) {
        case kVK_UpArrow: key = .up
        case kVK_DownArrow: key = .down
        case kVK_Return, kVK_ANSI_KeypadEnter: key = .enter
        case kVK_Escape: key = .escape
        case kVK_Delete: key = .delete
        default:
            // With ⌘ held, layouts for other scripts give Latin letters.
            guard let typed = event.characters(byApplyingModifiers: hasCommand ? .command : []), !typed.isEmpty
            else { return nil }
            key = .character(typed.lowercased())
        }
        self.init(
            key, command: hasCommand, otherModifiers: !flags.isDisjoint(with: [.shift, .option, .control]),
            isRepeat: event.isARepeat)
    }
}

extension Shortcut {
    /// Nil unless the key is a letter or a number.
    public init?(_ event: NSEvent) {
        let key =
            Keyboard.character(event.keyCode, withCommand: true)
            ?? Keyboard.character(event.keyCode, withCommand: false)
        guard let key, key.count == 1, key.allSatisfy({ $0.isLetter || $0.isNumber }) else { return nil }
        let held = Modifiers.sameInAppKit.filter { event.modifierFlags.contains($0.appKit) }.map(\.tuck)
        self.init(keyCode: event.keyCode, modifiers: Modifiers(held), key: key)
    }
}

extension Shortcut.Modifiers {
    fileprivate static let sameInAppKit: [(tuck: Self, appKit: NSEvent.ModifierFlags)] = [
        (.control, .control), (.option, .option), (.command, .command), (.shift, .shift),
    ]
    /// For showing the shortcut in a menu.
    public var appKitFlags: NSEvent.ModifierFlags {
        NSEvent.ModifierFlags(Self.sameInAppKit.filter { contains($0.tuck) }.map(\.appKit))
    }
}
