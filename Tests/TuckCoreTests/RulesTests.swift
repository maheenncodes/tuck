import CoreGraphics
import Foundation
import Testing

@testable import TuckCore

@Suite struct GuessTests {
    @Test(arguments: [
        ("https://example.com/a", StringType.url), ("http://x.test", .url), ("git status", .command),
        ("  npm run dev", .command), ("github is nice", .text), ("hello", .text), ("gitk", .text),
    ])
    func type(_ text: String, _ want: StringType) { #expect(Guess.type(of: text) == want) }

    @Test(arguments: [
        "VPN password", "Door passcode", "API key", "api_key", "My PIN", "GitHub token", "client secret", "pwd",
    ])
    func secret(_ name: String) { #expect(Guess.soundsSecret(name)) }
    @Test(arguments: ["Spinning", "Pinned docs", "Staging dashboard", "Passport form"])
    func notSecret(_ name: String) { #expect(!Guess.soundsSecret(name)) }
}

@Suite struct SearchTests {
    let items = [
        SavedString(name: "Server login", type: .command, body: "ssh -J proxy deploy@server.example.com"),
        SavedString(name: "Old proxying notes", type: .text, body: "x"),
        SavedString(name: "Start proxy", type: .command, body: "ssh -N proxy"),
        SavedString(name: "Proxy docs", type: .url, body: "https://example.com"),
        SavedString(name: "Café menu", type: .text, body: "x"),
        SavedString(name: "Preview password", type: .password, body: "hidden-proxy-value"),
    ]
    @Test func nameMatchesComeBeforeContentMatches() {
        #expect(
            Search.saved(items, query: "proxy").map(\.name) == [
                "Proxy docs", "Old proxying notes", "Start proxy", "Server login",
            ])
    }
    @Test func findsByPartOfContentAndIgnoresCaseAndAccents() {
        #expect(Search.saved(items, query: "SERVER.EX").map(\.name) == ["Server login"])
        #expect(Search.saved(items, query: "cafe").map(\.name) == ["Café menu"])
    }
    @Test func passwordsAreFoundByNameOnly() {
        #expect(Search.saved(items, query: "hidden").isEmpty)
        #expect(Search.saved(items, query: "preview").count == 1)
    }
    @Test func savedOrderWithoutAQuery() { #expect(Search.saved(items, query: " ") == items) }
}

@Suite struct ShortcutTests {
    @Test func labels() {
        #expect(Shortcut.openDefault.label == "⌘⇧V")
        #expect(Shortcut(keyCode: 9, modifiers: [.control, .option], key: "v").label == "⌃⌥V")
        #expect(Shortcut.saveDefault.label == "⌘⇧S")
    }
    @Test func refusesUnsafeCombinations() {
        func problem(_ m: Shortcut.Modifiers, _ code: UInt16 = 9, _ key: String = "V") -> String? {
            Shortcut(keyCode: code, modifiers: m, key: key).problem(other: .saveDefault)
        }
        #expect(problem([]) != nil)
        #expect(problem(.shift) != nil)
        #expect(problem(.command)?.contains("normal copy and paste") == true)
        #expect(problem(.command, 0, "A") != nil)
        #expect(problem([.command, .shift], 1, "S")?.contains("already your other") == true)
        #expect(problem(.option) == nil)
        #expect(problem([.control, .command]) == nil)
    }
    @Test func shortcutsSurviveARestart() {
        let lab = Lab()
        #expect(lab.settings.openShortcut == .openDefault && !lab.settings.welcomed && !lab.settings.hidesPasteHint)
        lab.settings.openShortcut = Shortcut(keyCode: 9, modifiers: .option, key: "V")
        #expect(AppSettings(defaults: UserDefaults(suiteName: lab.suite)!).openShortcut.label == "⌥V")
    }
}

@Suite struct PlacementTests {
    let screen = CGRect(x: 0, y: 0, width: 1440, height: 870)
    /// A display to the left with negative coordinates.
    let second = CGRect(x: -1920, y: -200, width: 1920, height: 1055)

    @Test func opensJustBelowTheCaret() {
        let caret = CGRect(x: 300, y: 700, width: 1, height: 18)
        let f = Placement.frame(size: .init(width: 480, height: 500), anchor: caret, above: false, visible: screen)
        #expect(f.minX == 300 && f.maxY == 692)
    }
    @Test func opensAboveNearTheBottom() {
        let caret = CGRect(x: 300, y: 80, width: 1, height: 18)
        #expect(Placement.opensAbove(anchor: caret, tallest: 560, visible: screen))
        let f = Placement.frame(size: .init(width: 480, height: 500), anchor: caret, above: true, visible: screen)
        #expect(f.minY == 106)
    }
    @Test func alwaysFullyOnScreen() {
        for visible in [screen, second] {
            for x in stride(from: visible.minX, through: visible.maxX, by: 60) {
                for y in stride(from: visible.minY, through: visible.maxY, by: 60) {
                    for height in [120.0, 520, 640, 2000] {
                        let a = CGRect(x: x, y: y, width: 1, height: 16)
                        let above = Placement.opensAbove(anchor: a, tallest: 640, visible: visible)
                        let f = Placement.frame(
                            size: .init(width: 480, height: height), anchor: a, above: above, visible: visible)
                        #expect(visible.contains(f))
                    }
                }
            }
        }
    }
    @Test func ignoresNonsenseCarets() {
        #expect(Placement.usableCaret(nil, screens: [screen]) == nil)
        #expect(Placement.usableCaret(.zero, screens: [screen]) == nil)
        #expect(Placement.usableCaret(.init(x: 9000, y: 10, width: 1, height: 16), screens: [screen]) == nil)
        #expect(Placement.usableCaret(.init(x: 50, y: 50, width: 0, height: 16), screens: [screen]) != nil)
    }
}
