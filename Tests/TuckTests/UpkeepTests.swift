import Foundation
import Testing

/// Checks on the project's own files, for promises that no single function can keep.
@Suite struct UpkeepTests {
    private static let project = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()

    /// The text of every file with this ending in a folder.
    private func texts(_ folder: String, _ ending: String) -> [String: String] {
        let folder = Self.project.appendingPathComponent(folder)
        let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
        var texts: [String: String] = [:]
        for case let file as URL in files! where file.pathExtension == ending {
            texts[file.lastPathComponent] = try? String(contentsOf: file, encoding: .utf8)
        }
        return texts
    }
    private func files(in folder: String, containing words: [String]) -> Set<String> {
        Set(texts(folder, "swift").filter { file in words.contains { file.value.contains($0) } }.keys)
    }

    @Test("Nothing leaves this Mac")
    func noNetwork() {
        let words = [
            "import Network", "URLSession", "URLRequest", "NWConnection", "CFSocket", "WebKit", "print(", "NSLog",
            "os_log", "Logger(",
        ]
        #expect(files(in: "Sources", containing: words).isEmpty)
    }

    @Test("Private items do not need the Keychain")
    func noKeychain() {
        #expect(files(in: "Sources", containing: ["import Security", "SecItem"]) == ["Keychain.swift"])
        #expect(files(in: "Sources", containing: ["Vault.isAvailable ? Vault("]) == ["TuckController.swift"])
    }

    @Test("The clipboard is not watched")
    func clipboardNotWatched() {
        let users = files(in: "Sources", containing: ["NSPasteboard"])
        #expect(users == ["Clipboard.swift", "Paster.swift", "TuckController.swift"])
        // None of them repeats anything on a timer.
        #expect(users.isDisjoint(with: files(in: "Sources", containing: ["Timer", "repeats"])))
    }

    @Test("One app runs on both kinds of Mac")
    func bothKindsOfMac() throws {
        let script = try String(
            contentsOf: Self.project.appendingPathComponent("scripts/build-app.sh"), encoding: .utf8)
        let package = try String(contentsOf: Self.project.appendingPathComponent("Package.swift"), encoding: .utf8)
        #expect(script.contains("arm64 x86_64") && script.contains("lipo -create"))
        #expect(package.contains(".macOS(.v14)"))
    }

    @Test("The rules do not depend on the screens")
    func layers() {
        let screens = ["import AppKit", "import SwiftUI", "import TuckApp"]
        #expect(files(in: "Sources/TuckCore", containing: screens + ["import TuckMac", "import Security"]).isEmpty)
        #expect(files(in: "Sources/TuckMac", containing: ["import SwiftUI", "import TuckApp"]).isEmpty)
    }

    @Test("The specification and the tests match")
    func specification() {
        var scenarios: Set<String> = []
        var tag = ""
        for line in texts("spec", "feature").values.joined(separator: "\n").split(separator: "\n") {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("@") { tag = line }
            guard line.hasPrefix("Scenario"), let colon = line.firstIndex(of: ":") else { continue }
            if tag.isEmpty { scenarios.insert(line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)) }
            tag = ""
        }
        let tests = texts("Tests", "swift").values.flatMap {
            $0.matches(of: #/@Test\(\s*"([^"]+)"/#).map { String($0.1) }
        }
        #expect(scenarios.subtracting(tests).sorted() == [], "These scenarios have no test.")
        #expect(Set(tests).subtracting(scenarios).sorted() == [], "These tests have no scenario.")
        #expect(scenarios.count > 50)
    }
}
