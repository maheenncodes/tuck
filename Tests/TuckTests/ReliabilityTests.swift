import Foundation
import Testing
import TuckCore

@Suite struct ReliabilityTests {
    @Test("Items survive a restart")
    func restart() throws {
        let lab = Lab()
        try lab.addTexts("A", "B")
        _ = try lab.addPassword()
        #expect(lab.reopened().items == lab.library.items && lab.names == ["A", "B", "P"])
    }

    @Test("Only my account can read the file")
    func fileAccess() throws {
        let lab = Lab()
        try lab.addTexts("A")
        func access(_ url: URL) throws -> Int? {
            try FileManager.default.attributesOfItem(atPath: url.path)[.posixPermissions] as? Int
        }
        #expect(try access(lab.file) == 0o600 && access(lab.folder) == 0o700)
    }

    @Test("An unreadable file is kept, not overwritten")
    func unreadableFile() throws {
        let lab = Lab()
        try FileManager.default.createDirectory(at: lab.folder, withIntermediateDirectories: true)
        try Data("damaged".utf8).write(to: lab.file)
        let list = ListModel(library: lab.library)
        list.opened(pointer: .zero)
        #expect(list.notice?.text.contains("could not be read") == true)
        try lab.addTexts("New")
        let files = try FileManager.default.contentsOfDirectory(at: lab.folder, includingPropertiesForKeys: nil)
        #expect(files.contains { (try? String(contentsOf: $0, encoding: .utf8)) == "damaged" })
    }

    @Test("A failed save changes nothing")
    func failedSave() throws {
        let lab = Lab()
        // A file where the folder should be, so nothing can be written.
        try Data().write(to: lab.folder)
        let editor = lab.editor(text: "made-up", name: "My password")
        #expect(editor.save() == nil && editor.error != nil)
        #expect(lab.library.items.isEmpty && lab.secrets.secrets.isEmpty)
    }

    @Test("An interrupted private item clean-up is finished later")
    func cleanUp() throws {
        let lab = Lab()
        let deleted = try lab.addPassword("Deleted")
        let changed = try lab.addPassword("Changed")
        let usedAgain = try lab.addPassword("Used again")
        lab.secrets.failure = Refused()
        _ = try lab.library.delete(id: deleted.id)
        for item in [changed, usedAgain] {
            try lab.library.update(id: item.id, name: item.name, text: "made-up", type: .text)
        }
        lab.secrets.failure = nil
        // Deleting and undoing the text must not forget that its old password still has to go.
        try lab.library.restore(#require(try lab.library.delete(id: changed.id)))
        try lab.library.update(id: usedAgain.id, name: "Used again", text: "made-up-2", type: .password)
        #expect(lab.secrets.secrets.count == 3)

        let reopened = lab.reopened()
        #expect(lab.secrets.secrets == [usedAgain.id: "made-up-2"])
        #expect(reopened.items.map(\.name) == ["Changed", "Used again"])
    }

    @Test("Items from earlier versions still open")
    func earlierVersions() throws {
        let lab = Lab()
        // Never change this text. It is what Tuck has already written on people's Macs.
        let saved = """
            {"version": 1, "pendingDeletes": [], "items": [
              {"id": "11111111-1111-1111-1111-111111111111", "name": "Site", "type": "link", "body": "https://a.test"},
              {"id": "22222222-2222-2222-2222-222222222222", "name": "Run", "type": "command", "body": "git status"},
              {"id": "33333333-3333-3333-3333-333333333333", "name": "Key", "type": "password"},
              {"id": "44444444-4444-4444-4444-444444444444", "name": "Note", "type": "text", "body": "hi"}]}
            """
        try FileManager.default.createDirectory(at: lab.folder, withIntermediateDirectories: true)
        try Data(saved.utf8).write(to: lab.file)
        #expect(lab.names == ["Site", "Run", "Key", "Note"])
        #expect(lab.library.items.map(\.type) == [.link, .command, .password, .text])
        #expect(lab.library.loadProblem == nil)

        let defaults = UserDefaults(suiteName: lab.name)!
        defaults.set(Data(#"{"keyCode":9,"key":"V","modifiers":3}"#.utf8), forKey: "openShortcut")
        #expect(lab.settings.openShortcut.label == "⌃⌥V")
    }

    @Test("Search feels instant with a thousand items")
    func speed() {
        let items = (1...1000).map {
            SavedItem(name: "Item \($0)", type: .text, body: String(repeating: "some text ", count: 20) + "\($0)")
        }
        // The best of five, because other tests run at the same time and slow some of them down.
        let times = (1...5).map { _ in
            ContinuousClock().measure { #expect(Search.find("999", in: items).count == 1) }
        }
        #expect(times.min()! < .milliseconds(100))
    }
}
