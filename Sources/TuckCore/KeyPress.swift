/// A key, without anything Mac-specific about it.
public struct KeyPress: Equatable {
    public enum Key: Equatable {
        case up, down, enter, escape, delete
        case character(String)
    }

    public let key: Key
    public let command: Bool
    /// Shift, Option or Control is held too.
    public let otherModifiers: Bool
    /// Sent again because the key is being held down.
    public let isRepeat: Bool

    public init(_ key: Key, command: Bool = false, otherModifiers: Bool = false, isRepeat: Bool = false) {
        self.key = key
        self.command = command
        self.otherModifiers = otherModifiers
        self.isRepeat = isRepeat
    }
}
