/// Asks for Touch ID before a saved password is used, if the user turned that on.
/// It guards the content only while Tuck is asked for it. The secret store protects it the rest of the time.
public final class PasswordLock {
    /// Asks the user who they are. The reason finishes the sentence "Tuck is trying to …".
    public typealias Ask = (_ reason: String, _ answer: @escaping (Bool) -> Void) -> Void

    private let settings: AppSettings
    private let ask: Ask

    public init(settings: AppSettings, ask: @escaping Ask) {
        self.settings = settings
        self.ask = ask
    }

    /// Only passwords are ever locked.
    public func unlock(_ item: SavedItem, to reason: String, then: @escaping (_ isAllowed: Bool) -> Void) {
        if settings.asksBeforePasswords, item.type == .password { ask(reason, then) } else { then(true) }
    }

    /// Turning it on needs no check. Turning it off does, so that nobody else can.
    public func flip() {
        guard settings.asksBeforePasswords else {
            settings.asksBeforePasswords = true
            return
        }
        ask("stop protecting your private items") { [settings] isUser in
            if isUser { settings.asksBeforePasswords = false }
        }
    }
}
