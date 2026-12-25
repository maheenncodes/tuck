import Combine
import Foundation

/// Everything the add and edit window does, without any drawing. Nothing is stored before `save`.
public final class EditorModel: ObservableObject {
    public enum Mode: Equatable {
        case add
        /// Adding what is on the clipboard.
        case copied
        case edit(SavedItem)
    }

    @Published public var text: String { didSet { if text != oldValue { error = nil } } }
    @Published public var name: String {
        didSet {
            guard name != oldValue else { return }
            error = nil
            let wasOn = password.isOn
            password.nameChanged(to: name)
            if password.isOn, !wasOn { isShown = false }
        }
    }
    @Published public private(set) var password: PasswordSwitch
    /// The password can be read on screen.
    @Published public private(set) var isShown = false
    /// A saved password that has not been read from the secret store.
    @Published public private(set) var isSealed: Bool
    @Published public private(set) var error: String?

    /// The item being edited, or nil when adding.
    public let editing: SavedItem?
    public let heading: String
    private let library: Library
    private let lock: PasswordLock

    public init(
        _ mode: Mode, text: String = "", name: String = "", isPassword: Bool = false, library: Library,
        lock: PasswordLock
    ) {
        self.library = library
        self.lock = lock
        if case .edit(let item) = mode {
            let isPassword = item.type == .password
            editing = item
            heading = "Edit item"
            self.text = item.body ?? ""
            self.name = item.name
            password = PasswordSwitch(isOn: isPassword, userSaidNo: !isPassword)
            isSealed = isPassword
        } else {
            editing = nil
            heading = mode == .copied ? "Save what you copied" : "Add an item"
            self.text = text
            self.name = name
            password = PasswordSwitch(isOn: isPassword)
            isSealed = false
            password.nameChanged(to: name)
        }
    }

    public var type: ItemType { password.isOn ? .password : Guess.type(of: text) }

    public func toggleShown() {
        if isShown { isShown = false } else { unseal { $0.isShown = true } }
    }

    public func flipPassword() {
        // Turning it off shows the content, so that has to be read first.
        if password.isOn { unseal { $0.flip() } } else { flip() }
    }
    private func flip() {
        password.flip()
        isShown = false
    }

    /// Reads the saved password if that is still needed, and then carries on.
    private func unseal(then carryOn: @escaping (EditorModel) -> Void) {
        // Anything typed replaces the saved password, so there is nothing to read.
        guard isSealed, text.isEmpty, let editing else {
            isSealed = false
            return carryOn(self)
        }
        lock.unlock(editing, to: "show a private item") { [weak self] isAllowed in
            guard let self, isAllowed else { return }
            do {
                text = try library.text(of: editing)
                isSealed = false
                carryOn(self)
            } catch { self.error = error.localizedDescription }
        }
    }

    /// Returns what was saved, or nil after setting `error`.
    public func save() -> SavedItem.ID? {
        let keepsPassword = isSealed && text.isEmpty
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if !keepsPassword, text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            error = "Add the text you want to paste."
            return nil
        }
        if name.isEmpty {
            error = "Give it a name so you can find it later."
            return nil
        }
        do {
            guard let editing else { return try library.add(name: name, text: text, type: type).id }
            try library.update(id: editing.id, name: name, text: keepsPassword ? nil : text, type: type)
            return editing.id
        } catch {
            self.error = error.localizedDescription
            return nil
        }
    }
}
