import Foundation
import Testing

@testable import TuckCore

@Suite struct LibraryTests {
    @Test func survivesARestart() throws {
        let lab = Lab()
        try lab.library.add(name: "Site", text: "https://example.com", type: .url)
        let again = lab.reopened()
        #expect(again.items == lab.library.items && again.items.first?.body == "https://example.com")
        let mode = try FileManager.default.attributesOfItem(atPath: lab.file.path)[.posixPermissions] as? Int
        #expect(mode == 0o600)
    }
    @Test func passwordContentNeverReachesTheFile() throws {
        let lab = Lab()
        let secret = "made-up-\(UUID().uuidString)"
        let item = try lab.library.add(name: "Preview", text: secret, type: .password)
        #expect(!lab.fileText.contains(secret) && lab.fileText.contains("Preview"))
        #expect(try lab.library.text(of: item) == secret)
        let plain = try lab.library.add(name: "Oops", text: secret + "x", type: .text)
        try lab.library.update(id: plain.id, name: "Oops", text: secret + "x", type: .password)
        #expect(!lab.fileText.contains(secret))
    }
    @Test func aFailedKeychainSavesNothing() {
        let lab = Lab()
        lab.secrets.failure = SecretError(status: errSecAuthFailed)
        #expect(throws: SecretError.self) { try lab.library.add(name: "P", text: "made-up", type: .password) }
        #expect(lab.library.items.isEmpty && !lab.fileText.contains("made-up"))
    }
    @Test func updateKeepsOneCopyAndCleansUpThePassword() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "P", text: "made-up", type: .password)
        try lab.library.update(id: item.id, name: "Renamed", text: nil, type: .password)
        #expect(lab.secrets.secrets[item.id] == "made-up" && lab.library.items.map(\.name) == ["Renamed"])
        try lab.library.update(id: item.id, name: "Renamed", text: "made-up", type: .text)
        #expect(lab.secrets.secrets.isEmpty && lab.library.items.count == 1)
    }
    @Test func aFailedKeychainRemovalIsTriedAgain() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "P", text: "made-up", type: .password)
        lab.secrets.failure = SecretError(status: errSecAuthFailed)
        try lab.library.update(id: item.id, name: "P", text: "made-up", type: .text)
        lab.secrets.failure = nil
        #expect(lab.secrets.secrets.count == 1)
        // Deleting and undoing the text must not forget the leftover item.
        try lab.library.restore(try #require(try lab.library.delete(id: item.id)))
        let again = lab.reopened()
        #expect(lab.secrets.secrets.isEmpty && again.items.first?.body == "made-up")
    }
    @Test func aPasswordAgainIsNotRemovedByAnOldRetry() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "P", text: "made-up", type: .password)
        lab.secrets.failure = SecretError(status: errSecAuthFailed)
        try lab.library.update(id: item.id, name: "P", text: "made-up", type: .text)
        lab.secrets.failure = nil
        try lab.library.update(id: item.id, name: "P", text: "made-up-2", type: .password)
        #expect(try lab.reopened().text(of: item) == "made-up-2")
    }
    @Test func deleteUndoAndCleanUpAfterACrash() throws {
        let lab = Lab()
        try lab.library.add(name: "A", text: "a", type: .text)
        let p = try lab.library.add(name: "P", text: "made-up", type: .password)
        try lab.library.add(name: "C", text: "c", type: .text)
        let gone = try #require(try lab.library.delete(id: p.id))
        #expect(lab.library.items.map(\.name) == ["A", "C"])
        try lab.library.restore(gone)
        #expect(lab.library.items.map(\.name) == ["A", "P", "C"])
        #expect(try lab.library.text(of: p) == "made-up")
        _ = try lab.library.delete(id: p.id)
        #expect(lab.secrets.secrets.count == 1)  // Still there while Undo is offered.
        _ = lab.reopened()
        #expect(lab.secrets.secrets.isEmpty)
    }
    @Test func anUnreadableFileIsKept() throws {
        let lab = Lab()
        try FileManager.default.createDirectory(at: lab.dir, withIntermediateDirectories: true)
        try Data("broken".utf8).write(to: lab.file)
        #expect(lab.library.loadProblem != nil)
        try lab.library.add(name: "New", text: "n", type: .text)
        let names = try FileManager.default.contentsOfDirectory(atPath: lab.dir.path)
        #expect(names.contains { $0.hasPrefix("strings-unreadable-") })
    }
    /// Uses the real login Keychain under a throwaway service name, and removes the item again.
    /// Off unless TUCK_KEYCHAIN_TEST=1, because macOS could show a prompt.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["TUCK_KEYCHAIN_TEST"] == "1"))
    func realKeychainRoundTrip() throws {
        let store = KeychainSecretStore(service: "io.github.maheenncodes.tuck.test.\(UUID().uuidString)")
        let id = UUID()
        defer { try? store.delete(id) }
        try store.set("made-up-1", for: id)
        #expect(try store.get(id) == "made-up-1")
        try store.set("made-up-2", for: id)
        #expect(try store.get(id) == "made-up-2")
        try store.delete(id)
        #expect(throws: SecretError(status: errSecItemNotFound)) { try store.get(id) }
        try store.delete(id)
    }
}
