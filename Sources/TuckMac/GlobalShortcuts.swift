import Carbon.HIToolbox
import Foundation
import TuckCore

/// Shortcuts that work in every app. macOS needs no permission for these.
public final class GlobalShortcuts {
    private var registered: [EventHotKeyRef] = []
    private var actions: [UInt32: () -> Void] = [:]

    public init() {
        var pressed = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        // This is a C function, so it finds its way back here through a pointer. Tuck keeps one of these until it quits.
        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, pointer in
                var id = EventHotKeyID()
                GetEventParameter(
                    event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
                    MemoryLayout<EventHotKeyID>.size, nil, &id)
                let shortcuts = Unmanaged<GlobalShortcuts>.fromOpaque(pointer!).takeUnretainedValue()
                DispatchQueue.main.async { shortcuts.actions[id.id]?() }
                return noErr
            }, 1, &pressed, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    /// Returns false when macOS refuses the shortcut.
    public func add(_ shortcut: Shortcut, action: @escaping () -> Void) -> Bool {
        let keys: [(Shortcut.Modifiers, Int)] = [
            (.command, cmdKey), (.option, optionKey), (.control, controlKey), (.shift, shiftKey),
        ]
        let modifiers = keys.filter { shortcut.modifiers.contains($0.0) }.reduce(0) { $0 | $1.1 }
        let id = UInt32(actions.count + 1)
        var reference: EventHotKeyRef?
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode), UInt32(modifiers), EventHotKeyID(signature: 0x5455_434B, id: id),  // "TUCK"
            GetApplicationEventTarget(), 0, &reference)
        guard status == noErr, let reference else { return false }
        registered.append(reference)
        actions[id] = action
        return true
    }

    public func removeAll() {
        for reference in registered { UnregisterEventHotKey(reference) }
        registered = []
        actions = [:]
    }
}
