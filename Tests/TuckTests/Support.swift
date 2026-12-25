import AppKit
import Testing
import TuckCore
import TuckMac

/// Everything a test needs, kept away from the user's own clipboard, settings, files and passwords.
final class Lab {
    let name = "tuck-test-\(UUID().uuidString)"
    let secrets = MemorySecretStore()
    lazy var folder = FileManager.default.temporaryDirectory.appendingPathComponent(name)
    lazy var file = folder.appendingPathComponent("saved-items.json")
    lazy var clipboard = NSPasteboard(name: .init(name))
    lazy var settings = AppSettings(defaults: UserDefaults(suiteName: name)!)
    lazy var library = Library(folder: folder, secrets: secrets)

    /// What Touch ID was asked for, and what it answers.
    var questions: [String] = []
    var isTheUser = true
    lazy var lock = PasswordLock(settings: settings) { [unowned self] reason, answer in
        questions.append(reason)
        answer(isTheUser)
    }

    var fileText: String { (try? String(contentsOf: file, encoding: .utf8)) ?? "" }
    var names: [String] { library.items.map(\.name) }

    /// The library as it is after reopening Tuck.
    func reopened() -> Library { Library(folder: folder, secrets: secrets) }

    func addTexts(_ names: String...) throws {
        for name in names { try library.add(name: name, text: "text of \(name)", type: .text) }
    }
    func addPassword(_ name: String = "P", _ text: String = "made-up") throws -> SavedItem {
        try library.add(name: name, text: text, type: .password)
    }
    func editor(_ mode: EditorModel.Mode = .add, text: String = "", name: String = "") -> EditorModel {
        EditorModel(mode, text: text, name: name, library: library, lock: lock)
    }
    func copy(_ text: String, marks: String...) {
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        for mark in marks { item.setString("", forType: .init(mark)) }
        clipboard.clearContents()
        clipboard.writeObjects([item])
    }

    deinit {
        clipboard.releaseGlobally()
        try? FileManager.default.removeItem(at: folder)
        UserDefaults.standard.removePersistentDomain(forName: name)
    }
}

struct Refused: LocalizedError { var errorDescription: String? { "macOS said no." } }

/// The list, and what it asked the app to do.
final class ListLab {
    let lab = Lab()
    let model: ListModel
    var actions: [ListModel.Action] = []

    init(_ names: [String] = ["A", "B", "C", "D"]) throws {
        model = ListModel(library: lab.library)
        for name in names { try lab.addTexts(name) }
        model.onAction = { [unowned self] in actions.append($0) }
        model.opened(pointer: .zero)
    }

    var highlighted: String? { model.highlighted?.name }
    func item(_ name: String) -> SavedItem { lab.library.items.first { $0.name == name }! }

    @discardableResult
    func press(_ key: KeyPress.Key, command: Bool = false, isRepeat: Bool = false) -> Bool {
        model.handle(KeyPress(key, command: command, isRepeat: isRepeat))
    }
}
