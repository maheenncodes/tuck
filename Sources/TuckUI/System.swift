import AppKit
import ApplicationServices
import Carbon.HIToolbox
import ServiceManagement
import TuckCore

/// Everything outside the app, in one place so that it can be replaced.
public struct Outside {
    public var pasteboard: NSPasteboard
    public var defaults: UserDefaults
    public var directory: URL
    public var secrets: SecretStore
    /// Whether macOS lets the app press ⌘V.
    public var mayPaste: () -> Bool
    public var pressPaste: () -> Void
    public var caret: () -> CGRect?
    public var pointer: () -> CGPoint
    public var startsAtLogin: () -> Bool
    public var setStartsAtLogin: (Bool) throws -> Void
    /// Shows the macOS prompt, which has its own button to System Settings. Nothing else is opened with it.
    public var askForPastePermission: () -> Void
    public var openPasteSettings: () -> Void

    /// The user's real Mac.
    public static func real() -> Outside {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return Outside(
            pasteboard: .general,
            defaults: .standard,
            // The folder and the app id keep the working name from before "Tuck", so saved strings stay found.
            directory: support.appendingPathComponent("Tuck"),
            secrets: KeychainSecretStore(),
            mayPaste: { AXIsProcessTrusted() },
            pressPaste: Keyboard.pressPaste,
            caret: Caret.locate,
            pointer: { NSEvent.mouseLocation },
            startsAtLogin: { SMAppService.mainApp.status == .enabled },
            setStartsAtLogin: { on in
                if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
                if on, SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            },
            askForPastePermission: {
                // Adds the app to the Accessibility list. Only the user can switch it on there.
                _ = AXIsProcessTrustedWithOptions(
                    [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary)
            },
            openPasteSettings: {
                if let url = URL(
                    string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
                {
                    NSWorkspace.shared.open(url)
                }
            })
    }
}

enum Keyboard {
    /// The character a key gives in the current layout, or nil.
    static func character(_ code: UInt16, command: Bool = false) -> String? {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
            let pointer = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
        else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(pointer).takeUnretainedValue() as Data
        var dead: UInt32 = 0
        var length = 0
        var chars = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes {
            UCKeyTranslate(
                $0.bindMemory(to: UCKeyboardLayout.self).baseAddress!, code, UInt16(kUCKeyActionDown),
                command ? UInt32(cmdKey >> 8) : 0, UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask),
                &dead, 4, &length, &chars)
        }
        return status == noErr && length > 0 ? String(utf16CodeUnits: chars, count: length) : nil
    }

    /// The key that means V with ⌘ held, which differs on layouts such as Dvorak.
    static var pasteKey: UInt16 {
        let v = UInt16(kVK_ANSI_V)
        if character(v, command: true)?.lowercased() == "v" { return v }
        return (0..<128).first { character($0, command: true)?.lowercased() == "v" } ?? v
    }

    static func pressPaste() {
        let source = CGEventSource(stateID: .privateState)
        let key = pasteKey
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: down)
            event?.flags = .maskCommand
            event?.post(tap: .cghidEventTap)
        }
    }
}

enum Caret {
    /// Where the text cursor is on screen, if the app in front says. Needs the same permission as pasting.
    static func locate() -> CGRect? {
        guard AXIsProcessTrusted() else { return nil }
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.2)
        guard let focused = copy(system, kAXFocusedUIElementAttribute), CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return nil }
        let element = focused as! AXUIElement
        AXUIElementSetMessagingTimeout(element, 0.2)
        guard let range = copy(element, kAXSelectedTextRangeAttribute) else { return nil }
        var out: CFTypeRef?
        guard
            AXUIElementCopyParameterizedAttributeValue(
                element, kAXBoundsForRangeParameterizedAttribute as CFString, range, &out) == .success,
            let value = out, CFGetTypeID(value) == AXValueGetTypeID()
        else { return nil }
        var rect = CGRect.zero
        guard AXValueGetValue(value as! AXValue, .cgRect, &rect), let main = NSScreen.screens.first else { return nil }
        // Accessibility measures down from the top of the main screen, AppKit up from its bottom.
        rect.origin.y = main.frame.maxY - rect.maxY
        return rect
    }
    private static func copy(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
        var out: CFTypeRef?
        return AXUIElementCopyAttributeValue(element, name as CFString, &out) == .success ? out : nil
    }
}

/// Shortcuts that work in every app. This macOS call needs no permission.
final class GlobalShortcuts {
    private var handler: EventHandlerRef?
    private var keys: [UInt32: EventHotKeyRef] = [:]
    fileprivate var actions: [UInt32: () -> Void] = [:]

    init() {
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, me in
                var id = EventHotKeyID()
                GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                    MemoryLayout<EventHotKeyID>.size, nil, &id)
                let center = Unmanaged<GlobalShortcuts>.fromOpaque(me!).takeUnretainedValue()
                DispatchQueue.main.async { center.actions[id.id]?() }
                return noErr
            }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
    }

    /// False when macOS refuses the combination.
    func set(_ id: UInt32, _ shortcut: Shortcut, _ action: @escaping () -> Void) -> Bool {
        if let old = keys.removeValue(forKey: id) { UnregisterEventHotKey(old) }
        actions[id] = action
        var flags = 0
        if shortcut.modifiers.contains(.command) { flags |= cmdKey }
        if shortcut.modifiers.contains(.option) { flags |= optionKey }
        if shortcut.modifiers.contains(.control) { flags |= controlKey }
        if shortcut.modifiers.contains(.shift) { flags |= shiftKey }
        var ref: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode), UInt32(flags), EventHotKeyID(signature: 0x434C_4950, id: id),
            GetApplicationEventTarget(), 0, &ref)
        keys[id] = ref
        return status == noErr && ref != nil
    }
    func removeAll() {
        keys.values.forEach { UnregisterEventHotKey($0) }
        keys = [:]
    }
}

extension KeyPress {
    init?(_ event: NSEvent) {
        let flags = event.modifierFlags
        let key: Key
        switch Int(event.keyCode) {
        case kVK_UpArrow: key = .up
        case kVK_DownArrow: key = .down
        case kVK_Return, kVK_ANSI_KeypadEnter: key = .enter
        case kVK_Escape: key = .escape
        case kVK_Delete: key = .delete
        default:
            // Digits by key position, because on some layouts the number row needs Shift.
            let row = [
                kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5, kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8,
                kVK_ANSI_9,
            ]
            if flags.contains(.command), let i = row.firstIndex(of: Int(event.keyCode)) {
                key = .character("\(i + 1)")
            } else {
                // With ⌘ held, layouts for other scripts give Latin letters.
                let typed = event.characters(byApplyingModifiers: flags.contains(.command) ? .command : []) ?? ""
                guard !typed.isEmpty else { return nil }
                key = .character(typed.lowercased())
            }
        }
        self.init(
            key, command: flags.contains(.command), shift: flags.contains(.shift), option: flags.contains(.option),
            isRepeat: event.isARepeat)
    }
}
