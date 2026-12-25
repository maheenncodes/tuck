import Foundation
import Testing
import TuckCore
import TuckMac

@Suite struct PasswordTests {
    @Test("A private item's content is kept apart")
    func keptApart() throws {
        let lab = Lab()
        let password = try lab.addPassword("Preview", "made-up-secret")
        #expect(lab.secrets.secrets == [password.id: "made-up-secret"])
        #expect(lab.fileText.contains("Preview") && !lab.fileText.contains("made-up-secret"))
        #expect(try lab.library.text(of: password) == "made-up-secret")
    }

    @Test("Private items are always dots in the list")
    func dots() throws {
        let lab = Lab()
        let short = try lab.addPassword("Short", "x")
        let long = try lab.addPassword("Long", String(repeating: "x", count: 50))
        #expect(short.preview == SavedItem.dots && long.preview == SavedItem.dots)
    }

    @Test("Private items are found by name only")
    func search() throws {
        let lab = Lab()
        _ = try lab.addPassword("Preview", "hidden")
        #expect(Search.find("hidden", in: lab.library.items).isEmpty)
        #expect(Search.find("preview", in: lab.library.items).count == 1)
    }

    // MARK: The password switch

    @Test(
        "A name that sounds secret turns the private switch on",
        arguments: [
            ("VPN password", true), ("Door passcode", true), ("API key", true), ("api_key", true),
            ("GitHub token", true), ("client secret", true), ("My PIN", true), ("pwd", true),
            ("Staging dashboard", false), ("Spinning", false), ("Pinned docs", false), ("Passport form", false),
        ])
    func automaticSwitch(name: String, isOn: Bool) {
        let typed = Lab().editor(text: "made-up")
        typed.name = name
        #expect(typed.password.isOn == isOn && typed.password.isAutomatic == isOn)
        #expect(Lab().editor(name: name).password.isOn == isOn)
    }

    @Test("My own choice beats the guess")
    func ownChoice() {
        let editor = Lab().editor(text: "git status", name: "password")
        editor.flipPassword()
        editor.name = "password help"
        #expect(!editor.password.isOn && editor.type == .command)
        // Without a choice of mine, it follows the name both ways.
        let other = Lab().editor(name: "password")
        other.name = "pass"
        #expect(!other.password.isOn)
    }

    @Test("A copied password is recognised")
    func recognised() {
        let lab = Lab()
        lab.copy("made-up", marks: "org.nspasteboard.ConcealedType")
        #expect(lab.clipboard.isMarkedAsPassword)
        lab.copy("text")
        #expect(!lab.clipboard.isMarkedAsPassword)
    }

    // MARK: Editing

    @Test("A private item is read only when needed")
    func readWhenNeeded() throws {
        let lab = Lab()
        let password = try lab.addPassword()
        let editor = lab.editor(.edit(password))
        #expect(editor.isSealed && editor.text.isEmpty)
        editor.name = "Renamed"
        #expect(editor.save() == password.id)
        #expect(lab.names == ["Renamed"] && lab.secrets.secrets[password.id] == "made-up")
        #expect(editor.isSealed)
        editor.toggleShown()
        #expect(editor.isShown && editor.text == "made-up")
    }

    @Test("Typing replaces a private item")
    func replacing() throws {
        let lab = Lab()
        let password = try lab.addPassword()
        let editor = lab.editor(.edit(password))
        editor.text = "new"
        editor.toggleShown()
        #expect(editor.text == "new")
        #expect(editor.save() == password.id && lab.secrets.secrets[password.id] == "new")
    }

    @Test("Making an item private removes it from the file")
    func textToPassword() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "Oops", text: "made-up-secret", type: .text)
        #expect(lab.fileText.contains("made-up-secret"))
        let editor = lab.editor(.edit(item))
        editor.flipPassword()
        #expect(editor.save() == item.id)
        #expect(!lab.fileText.contains("made-up-secret") && lab.secrets.secrets[item.id] == "made-up-secret")
    }

    @Test("Making an item normal again removes its private copy")
    func passwordToText() throws {
        let lab = Lab()
        let editor = lab.editor(.edit(try lab.addPassword()))
        editor.flipPassword()
        #expect(editor.save() != nil)
        #expect(lab.secrets.secrets.isEmpty && lab.library.items.first?.body == "made-up")
    }

    // MARK: Deleting

    @Test("A deleted private item can be undone")
    func undo() throws {
        let list = try ListLab()
        let password = try list.lab.addPassword()
        list.model.delete(password)
        list.model.undo()
        #expect(try list.lab.library.text(of: password) == "made-up")
        list.model.closed()
        #expect(try list.lab.library.text(of: password) == "made-up")
    }

    @Test("A deleted private item is gone when Undo is gone")
    func undoGone() throws {
        let list = try ListLab()
        list.model.delete(try list.lab.addPassword())
        #expect(list.lab.secrets.secrets.count == 1)
        list.model.closed()
        #expect(list.lab.secrets.secrets.isEmpty)
    }

    @Test("Undo never loses a private item after several deletes", arguments: [ItemType.text, .password])
    func severalDeletes(first: ItemType) throws {
        let list = try ListLab([])
        let other = try list.lab.library.add(name: "Other", text: "made-up-1", type: first)
        let password = try list.lab.addPassword("P", "made-up-2")
        list.model.delete(other)
        list.model.delete(password)
        list.model.undo()
        list.model.closed()
        #expect(list.lab.names == ["P"] && list.lab.secrets.secrets == [password.id: "made-up-2"])
    }

    // MARK: Touch ID

    @Test("Touch ID is off until I turn it on")
    func offAtFirst() throws {
        let lab = Lab()
        let password = try lab.addPassword()
        var isAllowed = false
        lab.lock.unlock(password, to: "use a saved password") { isAllowed = $0 }
        lab.editor(.edit(password)).toggleShown()
        #expect(isAllowed && lab.questions.isEmpty)
    }

    @Test("Tuck can ask for Touch ID before using a private item")
    func asks() throws {
        let lab = Lab()
        lab.settings.asksBeforePasswords = true
        let password = try lab.addPassword()
        let editor = lab.editor(.edit(password))

        lab.isTheUser = false
        var isAllowed = true
        lab.lock.unlock(password, to: "use a saved password") { isAllowed = $0 }
        editor.toggleShown()
        editor.flipPassword()
        #expect(!isAllowed && !editor.isShown && editor.password.isOn && editor.text.isEmpty)
        #expect(lab.questions.count == 3)

        lab.isTheUser = true
        editor.toggleShown()
        #expect(editor.isShown && editor.text == "made-up")
    }

    @Test("Touch ID is not needed for other items", arguments: [ItemType.link, .command, .text])
    func otherItems(type: ItemType) {
        let lab = Lab()
        lab.settings.asksBeforePasswords = true
        var isAllowed = false
        lab.lock.unlock(SavedItem(name: "A", type: type, body: "a"), to: "use it") { isAllowed = $0 }
        #expect(isAllowed && lab.questions.isEmpty)
    }

    @Test("Renaming or replacing a private item does not need Touch ID")
    func doesNotAsk() throws {
        let lab = Lab()
        lab.settings.asksBeforePasswords = true
        lab.isTheUser = false
        let password = try lab.addPassword()
        let renamed = lab.editor(.edit(password))
        renamed.name = "Renamed"
        #expect(renamed.save() != nil)
        let replaced = lab.editor(.edit(password))
        replaced.text = "new"
        #expect(replaced.save() != nil)
        #expect(lab.questions.isEmpty && lab.secrets.secrets[password.id] == "new")
    }

    @Test("Turning Touch ID on works at once")
    func turningOn() {
        let lab = Lab()
        lab.lock.flip()
        #expect(lab.settings.asksBeforePasswords && lab.questions.isEmpty)
    }

    @Test("Only I can turn Touch ID off")
    func turningOff() {
        let lab = Lab()
        lab.settings.asksBeforePasswords = true
        lab.isTheUser = false
        lab.lock.flip()
        #expect(lab.settings.asksBeforePasswords && lab.questions.count == 1)
        lab.isTheUser = true
        lab.lock.flip()
        #expect(!lab.settings.asksBeforePasswords)
    }

    // MARK: When something goes wrong

    @Test("A problem with private items is explained and changes nothing")
    func problem() throws {
        let lab = Lab()
        let password = try lab.addPassword()
        let editor = lab.editor(.edit(password))
        lab.secrets.failure = Refused()

        editor.toggleShown()
        #expect(!editor.isShown && editor.error == "macOS said no.")
        editor.flipPassword()
        #expect(editor.password.isOn)
        editor.text = "new"
        #expect(editor.save() == nil && editor.error == "macOS said no.")
        let new = lab.editor(text: "made-up-2", name: "Another password")
        #expect(new.save() == nil && new.error == "macOS said no.")

        lab.secrets.failure = nil
        #expect(lab.names == ["P"] && lab.secrets.secrets == [password.id: "made-up"])
        #expect(!lab.fileText.contains("made-up-2"))
    }

    /// Uses the real Keychain with a name of its own, and cleans up. Off by default, because macOS could ask something.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["TUCK_KEYCHAIN_TEST"] == "1"))
    func realKeychain() throws {
        let keychain = Keychain(service: "tuck-test-\(UUID().uuidString)")
        let id = UUID()
        defer { try? keychain.delete(id) }
        for secret in ["made-up-1", "made-up-2"] {
            try keychain.set(secret, for: id)
            #expect(try keychain.get(id) == secret)
        }
        try keychain.delete(id)
        #expect(throws: KeychainError.self) { try keychain.get(id) }
        try keychain.delete(id)
    }
}
