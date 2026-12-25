import AppKit
import Testing
import TuckCore
import TuckMac

@Suite struct SaveTests {
    @Test("Copied files are not treated as text")
    func files() {
        let lab = Lab()
        lab.copy("report.pdf", marks: "public.file-url")
        #expect(lab.clipboard.plainText == nil)
    }

    @Test("Styled text is saved as plain text")
    func styledText() {
        let lab = Lab()
        let styled = NSAttributedString(string: "styled", attributes: [.foregroundColor: NSColor.red])
        lab.clipboard.clearContents()
        lab.clipboard.setData(styled.rtf(from: NSRange(location: 0, length: 6))!, forType: .rtf)
        #expect(lab.clipboard.plainText == "styled")
    }

    @Test("A new item goes to the end of the list")
    func order() throws {
        let lab = Lab()
        try lab.addTexts("First")
        let editor = lab.editor(.copied, text: "https://example.com/r", name: " Reports ")
        #expect(editor.save() == lab.library.items.last?.id)
        #expect(lab.names == ["First", "Reports"])
    }

    @Test("Text and a name are both needed")
    func bothNeeded() {
        let lab = Lab()
        let editor = lab.editor()
        #expect(editor.save() == nil && editor.error?.contains("text") == true)
        editor.text = "hello"
        #expect(editor.error == nil)
        #expect(editor.save() == nil && editor.error?.contains("name") == true)
        #expect(lab.library.items.isEmpty)
    }

    @Test(
        "The type is worked out from the text",
        arguments: [
            ("https://example.com/a", ItemType.link), ("git status", .command), ("  npm run dev", .command),
            ("hello", .text), ("github is nice", .text), ("gitk", .text),
        ])
    func type(text: String, type: ItemType) {
        #expect(Lab().editor(text: text).type == type)
    }

    @Test("Cancelling stores nothing")
    func cancelling() {
        let lab = Lab()
        _ = lab.editor(.copied, text: "made-up", name: "VPN password")
        #expect(lab.library.items.isEmpty && lab.secrets.secrets.isEmpty && lab.fileText.isEmpty)
    }

    // MARK: The "Saved" mark

    @Test("The saved item is marked in the list")
    func marked() throws {
        let list = try ListLab()
        let id = list.item("C").id
        list.model.opened(pointer: .zero, highlight: id)
        list.model.markSaved(id, thenClose: true)
        #expect(list.highlighted == "C" && list.model.mark?.id == id && list.model.mark?.text == "Saved")
        _ = list.model.savedMarkEnded(pointerIsOnList: false)
        #expect(list.model.mark == nil)
    }

    @Test("The list closes by itself after a quick save")
    func closesByItself() throws {
        let list = try ListLab()
        list.model.markSaved(list.item("A").id, thenClose: true)
        #expect(list.model.savedMarkEnded(pointerIsOnList: false) == .closeList)
    }

    @Test("The list stays open if I start using it after a save")
    func staysOpenInUse() throws {
        let uses: [(ListLab) -> Void] = [
            { $0.press(.down) },
            { $0.model.query = "b" },
            { $0.model.delete($0.item("B")) },
            { #expect($0.model.keepOpen()) },
        ]
        for use in uses {
            let list = try ListLab()
            list.model.markSaved(list.item("A").id, thenClose: true)
            use(list)
            #expect(list.model.savedMarkEnded(pointerIsOnList: false) == .nothing)
        }
    }

    @Test("The list waits while my pointer is on it")
    func waitsForPointer() throws {
        let list = try ListLab()
        list.model.markSaved(list.item("A").id, thenClose: true)
        #expect(list.model.savedMarkEnded(pointerIsOnList: true) == .keepWaiting)
        #expect(list.model.savedMarkEnded(pointerIsOnList: false) == .closeList)
    }

    @Test("The list stays open when I saved from the list")
    func staysOpenFromList() throws {
        let list = try ListLab()
        list.model.markSaved(list.item("A").id, thenClose: false)
        #expect(!list.model.keepOpen())
        #expect(list.model.savedMarkEnded(pointerIsOnList: false) == .nothing)
    }

    @Test("Still holding Enter after saving is not using the list")
    func heldEnter() throws {
        let list = try ListLab()
        list.model.markSaved(list.item("A").id, thenClose: true)
        list.press(.enter, isRepeat: true)
        #expect(list.actions.isEmpty)
        #expect(list.model.savedMarkEnded(pointerIsOnList: false) == .closeList)
    }
}
