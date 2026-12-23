import Combine
import Foundation

/// "This is a password". It switches itself on when the name sounds secret, and off again if the
/// name changes, but never argues with the user's own choice.
public struct PasswordSwitch: Equatable {
    public private(set) var isOn: Bool
    /// The name turned it on, not the user.
    public private(set) var auto = false
    private var refused: Bool

    public init(isOn: Bool = false, refused: Bool = false) {
        self.isOn = isOn
        self.refused = refused
    }
    public mutating func flip() {
        refused = isOn
        isOn.toggle()
        auto = false
    }
    public mutating func nameChanged(_ name: String) {
        let secret = Guess.soundsSecret(name)
        if secret, !isOn, !refused {
            isOn = true
            auto = true
        } else if !secret, auto {
            isOn = false
            auto = false
        }
    }
}

/// The one add/edit window without any drawing.
public final class EditorModel: ObservableObject {
    public enum Mode: Equatable {
        case copied, add
        case edit(SavedString)
    }

    public let mode: Mode
    @Published public var text: String { didSet { if text != oldValue { error = nil } } }
    @Published public var name: String {
        didSet {
            guard name != oldValue else { return }
            error = nil
            let was = password.isOn
            password.nameChanged(name)
            if !was, password.isOn { isShown = false }
        }
    }
    @Published public private(set) var password: PasswordSwitch
    @Published public private(set) var isShown = false
    @Published public private(set) var error: String?
    /// Editing a saved password whose content has not been read from the Keychain.
    @Published public private(set) var isSealed = false
    private let library: StringLibrary

    public init(mode: Mode, text: String = "", name: String = "", asPassword: Bool = false, library: StringLibrary) {
        self.mode = mode
        self.library = library
        if case .edit(let item) = mode {
            self.text = item.body ?? ""
            self.name = item.name
            password = PasswordSwitch(isOn: item.type == .password, refused: item.type != .password)
            isSealed = item.type == .password
        } else {
            self.text = text
            self.name = name
            password = PasswordSwitch(isOn: asPassword)
            password.nameChanged(name)
        }
    }

    public var editing: SavedString? {
        if case .edit(let s) = mode { return s }
        return nil
    }
    /// The icon and the stored type follow the switch, otherwise the text.
    public var type: StringType { password.isOn ? .password : Guess.type(of: text) }
    public var heading: String {
        switch mode {
        case .copied: return "Save what you copied"
        case .add: return "Add a string"
        case .edit: return "Edit string"
        }
    }

    /// Reads the saved password if it has not been read yet. False if that failed.
    private func unseal() -> Bool {
        guard isSealed, let item = editing else { return true }
        do {
            // Text typed over a sealed password replaces it, so keep that.
            if text.isEmpty { text = try library.text(of: item) }
            isSealed = false
            return true
        } catch {
            self.error = error.localizedDescription
            return false
        }
    }

    public func toggleShown() { if isShown { isShown = false } else if unseal() { isShown = true } }

    public func flipPassword() {
        guard !password.isOn || unseal() else { return }
        password.flip()
        isShown = false
    }

    /// Stores the string and returns its id, or sets `error`. Nothing is stored before this.
    public func save() -> UUID? {
        let keepsSecret = isSealed && text.isEmpty
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !keepsSecret, text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            error = "Add the text you want to paste."
            return nil
        }
        if cleanName.isEmpty {
            error = "Give it a name so you can find it later."
            return nil
        }
        do {
            guard let item = editing else { return try library.add(name: cleanName, text: text, type: type).id }
            try library.update(id: item.id, name: cleanName, text: keepsSecret ? nil : text, type: type)
            return item.id
        } catch {
            self.error = error.localizedDescription
            return nil
        }
    }
}
