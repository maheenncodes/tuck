import AppKit
import Testing

@testable import TuckCore

/// Everything a test needs, kept away from the user's clipboard, settings, files and passwords.
final class Lab {
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("clip-test-\(UUID().uuidString)")
    let suite = "clip-test-\(UUID().uuidString)"
    let board = NSPasteboard(name: .init("clip-test-\(UUID().uuidString)"))
    let secrets = MemorySecretStore()
    lazy var settings = AppSettings(defaults: UserDefaults(suiteName: suite)!)
    lazy var library = StringLibrary(directory: dir, secrets: secrets)
    var file: URL { dir.appendingPathComponent("strings.json") }
    var fileText: String { (try? String(contentsOf: file, encoding: .utf8)) ?? "" }

    func reopened() -> StringLibrary { StringLibrary(directory: dir, secrets: secrets) }
    func put(_ text: String, extra: [String] = []) {
        board.clearContents()
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        extra.forEach { item.setString("", forType: .init($0)) }
        board.writeObjects([item])
    }
    deinit {
        board.releaseGlobally()
        try? FileManager.default.removeItem(at: dir)
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }
}
