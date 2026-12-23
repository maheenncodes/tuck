import CoreGraphics
import Foundation
import Testing

@testable import TuckCore

@Suite struct DropdownTests {
    final class Log {
        var chosen: [String] = []
        var added: [String] = []
        var edited: [String] = []
        var closed = 0
    }
    func make(_ lab: Lab, _ count: Int = 4) throws -> (DropdownModel, Log) {
        for i in 0..<count { try lab.library.add(name: "Saved \(i)", text: "text \(i)", type: .text) }
        let m = DropdownModel(library: lab.library)
        let log = Log()
        m.onChoose = { log.chosen.append($0.name) }
        m.onAdd = { log.added.append($0) }
        m.onEdit = { log.edited.append($0.name) }
        m.onClose = { log.closed += 1 }
        m.opened(pointer: .zero)
        return (m, log)
    }
    func press(_ m: DropdownModel, _ key: KeyPress.Key, cmd: Bool = false) { _ = m.handle(KeyPress(key, command: cmd)) }

    @Test func arrowsMoveAndWrapAndEnterPastesTheHighlight() throws {
        let lab = Lab()
        let (m, log) = try make(lab)
        press(m, .enter)
        press(m, .down)
        press(m, .down)
        press(m, .enter)
        press(m, .down)
        press(m, .down)
        press(m, .enter)
        press(m, .up)
        press(m, .enter)
        #expect(log.chosen == ["Saved 0", "Saved 2", "Saved 0", "Saved 3"])
    }
    @Test func enterStraightAfterTypingPastesTheBestMatch() throws {
        let lab = Lab()
        let (m, log) = try make(lab)
        try lab.library.add(name: "Server login", text: "ssh -J proxy host", type: .command)
        try lab.library.add(name: "Start proxy", text: "ssh -N host", type: .command)
        press(m, .down)
        m.query = "proxy"
        press(m, .enter)
        #expect(log.chosen == ["Start proxy"])
    }
    @Test func arrowsTakeFocusBackToSearch() throws {
        let lab = Lab()
        let (m, _) = try make(lab)
        let before = m.focusRequests
        press(m, .down)
        #expect(m.focusRequests == before + 1)
    }
    @Test func aHeldEnterPastesOnce() throws {
        let lab = Lab()
        let (m, log) = try make(lab)
        press(m, .enter)
        _ = m.handle(KeyPress(.enter, isRepeat: true))
        #expect(log.chosen.count == 1)
    }
    @Test func numbersFollowTheVisibleRows() throws {
        let lab = Lab()
        let (m, log) = try make(lab, 11)
        #expect(m.rows.map(\.digit) == [1, 2, 3, 4, 5, 6, 7, 8, 9, nil, nil])
        press(m, .character("9"), cmd: true)
        m.query = "saved 5"
        press(m, .character("1"), cmd: true)
        press(m, .character("2"), cmd: true)
        #expect(log.chosen == ["Saved 8", "Saved 5"])
        #expect(!m.handle(KeyPress(.character("1"))))
    }
    @Test func aStillPointerDoesNotSelect() throws {
        let lab = Lab()
        let (m, _) = try make(lab)
        let still = CGPoint(x: 5, y: 5)
        m.opened(pointer: still)
        m.pointerMoved(to: still, over: m.rows[2].id)
        #expect(m.selected?.index == 0)
        press(m, .down)
        m.pointerMoved(to: still, over: m.rows[3].id)
        #expect(m.selected?.index == 1)
        m.pointerMoved(to: CGPoint(x: 6, y: 5), over: m.rows[3].id)
        #expect(m.selected?.index == 3)
    }
    @Test func enterWithNothingFoundOffersToAdd() throws {
        let lab = Lab()
        let (m, log) = try make(lab)
        m.query = " vpn "
        #expect(m.showsNoMatch)
        press(m, .enter)
        let empty = Lab()
        let (n, other) = try make(empty, 0)
        #expect(n.isFirstUse)
        press(n, .enter)
        #expect(log.added == ["vpn"] && log.chosen.isEmpty && other.added == [""])
    }
    @Test func deleteAndUndoFromTheKeyboard() throws {
        let lab = Lab()
        let (m, _) = try make(lab)
        press(m, .down)
        press(m, .delete, cmd: true)
        #expect(m.toast?.text == "Deleted Saved 1" && m.selected?.item.name == "Saved 2")
        press(m, .character("z"), cmd: true)
        #expect(m.toast == nil && m.selected?.item.name == "Saved 1" && m.selected?.index == 1)
        m.query = "Saved"
        #expect(!m.handle(KeyPress(.delete, command: true)))  // Belongs to the search field.
    }
    @Test func aDeletedPasswordLeavesTheKeychainOnceUndoIsGone() throws {
        let lab = Lab()
        let (m, _) = try make(lab)
        m.delete(try lab.library.add(name: "P", text: "made-up", type: .password))
        #expect(lab.secrets.secrets.count == 1)
        m.closed()
        #expect(lab.secrets.secrets.isEmpty)
    }
    @Test func undoAfterTwoPasswordsInARowKeepsTheSecond() throws {
        let lab = Lab()
        let (m, _) = try make(lab, 0)
        let a = try lab.library.add(name: "A", text: "made-up-a", type: .password)
        let b = try lab.library.add(name: "B", text: "made-up-b", type: .password)
        m.delete(a)
        m.delete(b)
        #expect(m.toast?.text == "Deleted B" && lab.secrets.secrets == [b.id: "made-up-b"])
        press(m, .character("z"), cmd: true)
        #expect(m.rows.map(\.item.name) == ["B"])
        #expect(try lab.library.text(of: b) == "made-up-b")
        m.closed()
        #expect(lab.secrets.secrets == [b.id: "made-up-b"])
    }
    @Test func undoAfterANormalStringThenAPasswordKeepsThePassword() throws {
        let lab = Lab()
        let (m, _) = try make(lab, 1)
        let p = try lab.library.add(name: "P", text: "made-up", type: .password)
        m.delete(m.rows[0].item)
        m.delete(p)
        m.undo()
        #expect(m.rows.map(\.item.name) == ["P"])
        #expect(try lab.library.text(of: p) == "made-up")
    }
    @Test func comingBackToASearchKeepsTheHighlight() throws {
        let lab = Lab()
        let (m, _) = try make(lab)
        m.query = "saved"
        press(m, .down)
        press(m, .down)
        let id = m.selectedID
        m.closed()
        m.opened(pointer: .zero, query: m.query, select: id)
        #expect(m.query == "saved" && m.selected?.item.name == "Saved 2")
        m.opened(pointer: .zero)
        #expect(m.query.isEmpty && m.selected?.index == 0)
    }
    @Test func editEscapeAndMaskedPasswords() throws {
        let lab = Lab()
        let (m, log) = try make(lab)
        press(m, .down)
        press(m, .character("e"), cmd: true)
        press(m, .escape)
        #expect(log.edited == ["Saved 1"] && log.closed == 1)
        try lab.library.add(name: "P", text: "made-up", type: .password)
        #expect(m.rows.last?.preview == Display.dots)
    }
}

@Suite struct EditorTests {
    @Test func aNameIsEnoughAndNewStringsGoLast() throws {
        let lab = Lab()
        try lab.library.add(name: "First", text: "1", type: .text)
        let e = EditorModel(mode: .copied, text: "https://example.com/r", library: lab.library)
        #expect(e.save() == nil && e.error?.contains("name") == true)
        e.name = " Reports "
        #expect(e.save() != nil)
        #expect(lab.library.items.map(\.name) == ["First", "Reports"] && lab.library.items.last?.type == .url)
    }
    @Test func theKeyboardRouteNeverSavesANamedPasswordAsText() {
        let lab = Lab()
        let e = EditorModel(mode: .add, library: lab.library)
        e.text = "made-up-secret"
        e.name = "VPN password"
        #expect(e.password.isOn && e.password.auto)
        _ = e.save()
        #expect(lab.library.items.first?.type == .password && !lab.fileText.contains("made-up-secret"))
        #expect(EditorModel(mode: .add, name: "vpn token", library: lab.library).password.isOn)
    }
    @Test func theUsersChoiceBeatsTheGuess() {
        let lab = Lab()
        let e = EditorModel(mode: .add, library: lab.library)
        e.text = "git status"
        e.name = "password"
        e.flipPassword()
        e.name = "password help"
        #expect(!e.password.isOn && e.type == .command)
        let f = EditorModel(mode: .add, library: lab.library)
        f.name = "password"
        f.name = "pass"
        #expect(!f.password.isOn)
    }
    @Test func theIconFollowsTheText() {
        let lab = Lab()
        let e = EditorModel(mode: .add, library: lab.library)
        e.text = "https://example.com"
        #expect(e.type == .url)
        e.text = "git status"
        #expect(e.type == .command)
        e.flipPassword()
        #expect(e.type == .password)
    }
    @Test func editingAPasswordReadsItOnlyWhenNeeded() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "P", text: "made-up", type: .password)
        let e = EditorModel(mode: .edit(item), library: lab.library)
        #expect(e.isSealed && e.text.isEmpty && !e.isShown)
        e.name = "Renamed"
        _ = e.save()
        #expect(lab.secrets.secrets[item.id] == "made-up" && lab.library.items.map(\.name) == ["Renamed"])
        e.toggleShown()
        #expect(e.isShown && e.text == "made-up")
        let typed = EditorModel(mode: .edit(item), library: lab.library)
        typed.text = "replaced"
        _ = typed.save()
        #expect(lab.secrets.secrets[item.id] == "replaced")
    }
    @Test func plainTextTurnedIntoAPasswordLeavesTheFile() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "Oops", text: "made-up-secret", type: .text)
        #expect(lab.fileText.contains("made-up-secret"))
        let e = EditorModel(mode: .edit(item), library: lab.library)
        e.flipPassword()
        _ = e.save()
        #expect(!lab.fileText.contains("made-up-secret") && lab.secrets.secrets[item.id] == "made-up-secret")
    }
    @Test func aKeychainErrorIsShownAndNothingChanges() throws {
        let lab = Lab()
        let item = try lab.library.add(name: "P", text: "made-up", type: .password)
        lab.secrets.failure = SecretError(status: errSecAuthFailed)
        let e = EditorModel(mode: .edit(item), library: lab.library)
        e.toggleShown()
        #expect(!e.isShown && e.error != nil)
        e.flipPassword()
        #expect(e.password.isOn)
    }
    @Test func closingKeepsNothing() {
        let lab = Lab()
        var e: EditorModel? = EditorModel(mode: .copied, text: "made-up", asPassword: true, library: lab.library)
        e?.name = "P"
        e = nil
        #expect(lab.library.items.isEmpty && lab.secrets.secrets.isEmpty && lab.fileText.isEmpty)
    }
}
