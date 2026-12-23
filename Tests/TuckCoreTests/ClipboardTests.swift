import AppKit
import Testing

@testable import TuckCore

@MainActor @Suite struct PasterTests {
    final class Keys {
        var pressed: [String] = []
        var later: [() -> Void] = []
    }
    func make(_ lab: Lab, _ keys: Keys) -> Paster {
        Paster(
            pasteboard: lab.board, pressPaste: { keys.pressed.append(lab.board.string(forType: .string) ?? "") },
            later: { _, work in keys.later.append(work) })
    }
    @Test func pastesPlainTextThenPutsTheLastCopyBack() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        lab.board.clearContents()
        let rich = NSAttributedString(string: "my copy", attributes: [.font: NSFont.boldSystemFont(ofSize: 20)])
        lab.board.writeObjects([rich])
        p.paste("saved string", secret: false)
        #expect(keys.pressed == ["saved string"])
        #expect(lab.board.data(forType: .rtf) == nil && lab.board.data(forType: .html) == nil)
        keys.later.forEach { $0() }
        #expect(lab.board.string(forType: .string) == "my copy")
        #expect(lab.board.data(forType: .rtf) != nil)
    }
    @Test func neverOverwritesANewerCopy() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        lab.put("old")
        p.paste("saved", secret: false)
        lab.put("newer")
        keys.later.forEach { $0() }
        #expect(lab.board.string(forType: .string) == "newer")
    }
    @Test func twoQuickPastesStillRestoreTheOriginal() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        lab.put("original")
        p.paste("one", secret: false)
        p.paste("two", secret: true)
        #expect(keys.pressed == ["one", "two"])
        keys.later.forEach { $0() }
        #expect(lab.board.string(forType: .string) == "original")
    }
    @Test func passwordsAreMarkedPrivateAndDoNotLinger() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        lab.board.clearContents()
        p.paste("made-up-secret", secret: true)
        #expect(lab.board.isMarkedSecret)
        keys.later.forEach { $0() }
        #expect(lab.board.string(forType: .string) == nil)
    }
    @Test func copyOnlyModeLeavesItForTheUser() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        lab.put("old")
        p.copy("saved", secret: false)
        #expect(keys.pressed.isEmpty && keys.later.isEmpty)
        #expect(lab.board.string(forType: .string) == "saved")
    }
    @Test func commandsNeverEndWithReturn() {
        #expect(Paster.pasteable("make deploy\n") == "make deploy")
        #expect(Paster.pasteable("a\nb\r\n\n") == "a\nb")
        #expect(Paster.pasteable("\n") == "")
        #expect(Paster.pasteable("make deploy\n   ") == "make deploy")
        #expect(Paster.pasteable("a\n b \r\n\t\n ") == "a\n b ")
        #expect(Paster.pasteable("ends in spaces  ") == "ends in spaces  ")
        #expect(Paster.pasteable(" \n ") == " " && Paster.pasteable("") == "")
    }
    @Test func everythingTheAppWritesStaysOnThisMac() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        var used: [NSPasteboard.ContentsOptions] = []
        p.prepare = {
            used.append($1)
            $0.prepareForNewContents(with: $1)
        }
        lab.put("the user's own")
        p.paste("saved", secret: false)
        p.flush()
        #expect(used == [.currentHostOnly, []])  // The user's own copy goes back as before.
        used = []
        p.copy("saved", secret: false)
        p.paste("one", secret: false)
        p.flush()
        p.paste("two", secret: true)
        p.flush()
        #expect(used == Array(repeating: .currentHostOnly, count: 5))  // A string the app left there stays local too.
        #expect(lab.board.string(forType: .string) == "saved")
        used = []
        lab.put("newer copy")
        p.paste("three", secret: false)
        p.flush()
        #expect(used == [.currentHostOnly, []])
    }
    @Test func pastingNeedsAnotherAppInFront() {
        #expect(Paster.canPaste(into: 200, own: 100))
        #expect(!Paster.canPaste(into: 100, own: 100) && !Paster.canPaste(into: nil, own: 100))
    }
    @Test func plainTextIsReadFromRTF() {
        let lab = Lab()
        let s = NSAttributedString(string: "styled", attributes: [.foregroundColor: NSColor.red])
        lab.board.clearContents()
        lab.board.setData(s.rtf(from: NSRange(location: 0, length: 6), documentAttributes: [:]), forType: .rtf)
        #expect(lab.board.plainText == "styled")
    }
    @Test func pictureTextAndSeveralItemsComeBackInEveryFormat() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        let picture = Data((0..<5000).map { UInt8($0 % 251) })
        let one = NSPasteboardItem()
        let two = NSPasteboardItem()
        one.setData(picture, forType: .png)
        one.setData(picture + picture, forType: .tiff)
        two.setString("caption", forType: .string)
        two.setData(Data("<b>caption</b>".utf8), forType: .html)
        two.setData(Data([1, 2, 3]), forType: .init("com.example.private-format"))
        lab.board.clearContents()
        lab.board.writeObjects([one, two])
        p.paste("saved", secret: false)
        #expect(lab.board.pasteboardItems?.count == 1 && lab.board.data(forType: .png) == nil)
        keys.later.forEach { $0() }
        let back = lab.board.pasteboardItems ?? []
        #expect(
            back.count == 2 && back[0].data(forType: .png) == picture && back[0].data(forType: .tiff)?.count == 10_000)
        #expect(back[1].string(forType: .string) == "caption" && back[1].string(forType: .html) == "<b>caption</b>")
        #expect(back[1].data(forType: .init("com.example.private-format")) == Data([1, 2, 3]))
    }
    @Test func aCopiedPasswordStaysAndIsMarked() {
        let lab = Lab()
        let keys = Keys()
        let p = make(lab, keys)
        p.copy("made-up", secret: true)
        p.flush()
        #expect(lab.board.string(forType: .string) == "made-up" && lab.board.isMarkedSecret && keys.later.isEmpty)
    }
    @Test func quittingPutsTheClipboardBackAtOnce() {
        let lab = Lab()
        let p = make(lab, Keys())
        lab.put("mine")
        p.paste("saved", secret: false)
        p.flush()
        #expect(lab.board.string(forType: .string) == "mine")
    }
    @Test func copiedFilesAreNotText() {
        let lab = Lab()
        lab.put("report.pdf", extra: ["public.file-url"])
        #expect(lab.board.plainText == nil)
    }
}
