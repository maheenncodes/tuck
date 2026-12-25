import Foundation
import Testing
import TuckCore
import TuckMac

/// These use the real security chip with made-up text and a temporary file. macOS asks nothing.
@Suite(.enabled(if: Vault.isAvailable)) struct VaultTests {
    private let lab = Lab()
    private let id = UUID()
    private var file: URL { lab.folder.appendingPathComponent("private-items.json") }
    private var text: String { (try? String(contentsOf: file, encoding: .utf8)) ?? "" }

    @Test("Private items are locked to this Mac")
    func locked() throws {
        let vault = Vault(folder: lab.folder)
        let other = UUID()
        try vault.set("made-up-1", for: id)
        try vault.set("made-up-2", for: id)
        try vault.set("Ünï ⌘ made-up", for: other)
        #expect(!text.contains("made-up"))
        #expect(try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int == 0o600)

        // After reopening Tuck.
        let reopened = Vault(folder: lab.folder)
        #expect(try reopened.get(id) == "made-up-2" && reopened.get(other) == "Ünï ⌘ made-up")
        try reopened.delete(id)
        try reopened.delete(id)
        #expect(throws: VaultError.self) { try reopened.get(id) }
        #expect(try reopened.get(other) == "Ünï ⌘ made-up" && !text.contains(id.uuidString))

        // One item's text cannot be passed off as another's.
        try text.replacingOccurrences(of: other.uuidString, with: id.uuidString)
            .write(to: file, atomically: true, encoding: .utf8)
        #expect(throws: VaultError.self) { try reopened.get(id) }
    }

    @Test(
        "A damaged private file is kept, not overwritten",
        arguments: ["damaged", "{\"version\":1,\"key\":\"AAAA\",\"items\":{}}"])
    func damaged(old: String) throws {
        try PrivateFile.write(Data(old.utf8), to: file)
        let vault = Vault(folder: lab.folder)
        #expect(throws: VaultError.self) { try vault.get(id) }
        #expect(VaultError.cannotOpen.localizedDescription.contains("type the text again"))
        try vault.set("made-up", for: id)
        #expect(try vault.get(id) == "made-up")
        let files = try FileManager.default.contentsOfDirectory(at: lab.folder, includingPropertiesForKeys: nil)
        #expect(files.contains { (try? String(contentsOf: $0, encoding: .utf8)) == old })
    }
}
