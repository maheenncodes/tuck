import AppKit
import Testing
import TuckCore

@testable import TuckMac

/// A paster with its own clipboard, that writes down key presses instead of making them.
private final class PasteLab {
    let lab = Lab()
    var pasted: [String?] = []
    /// How each write treats the user's other devices.
    var options: [NSPasteboard.ContentsOptions] = []
    private var later: [(time: TimeInterval, work: () -> Void)] = []
    private var now: TimeInterval = 0
    private(set) lazy var paster = Paster(
        clipboard: lab.clipboard,
        pressPaste: { [unowned self] in pasted.append(text) },
        later: { [unowned self] delay, work in later.append((now + delay, work)) })

    init() {
        paster.clear = { [unowned self] in
            options.append($1)
            $0.prepareForNewContents(with: $1)
        }
    }

    var clipboard: NSPasteboard { lab.clipboard }
    var text: String? { clipboard.string(forType: .string) }
    func aSecondPasses() { pass(1) }
    func pass(_ seconds: TimeInterval) {
        now += seconds
        let due = later.filter { $0.time <= now }
        later.removeAll { $0.time <= now }
        for next in due.sorted(by: { $0.time < $1.time }) { next.work() }
    }
}

@Suite struct PasteTests {
    @Test("Enter pastes the highlighted item")
    func enter() throws {
        let list = try ListLab()
        list.press(.down)
        list.press(.enter)
        list.press(.enter, isRepeat: true)
        #expect(list.actions == [.choose(list.item("B"))])
    }

    @Test("Pasting is always plain text")
    func plainText() {
        let lab = PasteLab()
        lab.paster.paste("saved", isPassword: false)
        #expect(lab.pasted == ["saved"])
        #expect(lab.clipboard.data(forType: .rtf) == nil && lab.clipboard.data(forType: .html) == nil)
    }

    @Test("What I had copied is put back")
    func putsBack() {
        let lab = PasteLab()
        let picture = NSPasteboardItem()
        let caption = NSPasteboardItem()
        picture.setData(Data([1, 2, 3]), forType: .png)
        caption.setString("caption", forType: .string)
        caption.setString("<b>caption</b>", forType: .html)
        caption.setData(Data([4, 5]), forType: .init("com.example.private"))
        lab.clipboard.clearContents()
        lab.clipboard.writeObjects([picture, caption])

        lab.paster.paste("saved", isPassword: false)
        #expect(lab.clipboard.data(forType: .png) == nil)
        lab.aSecondPasses()

        let items = lab.clipboard.pasteboardItems ?? []
        #expect(items.count == 2)
        #expect(items.first?.data(forType: .png) == Data([1, 2, 3]))
        #expect(items.last?.string(forType: .string) == "caption")
        #expect(items.last?.string(forType: .html) == "<b>caption</b>")
        #expect(items.last?.data(forType: .init("com.example.private")) == Data([4, 5]))
    }

    @Test("Two quick pastes still put back my own copy")
    func twoQuickPastes() {
        let lab = PasteLab()
        lab.lab.copy("mine")
        lab.paster.paste("one", isPassword: false)
        lab.paster.paste("two", isPassword: true)
        lab.aSecondPasses()
        #expect(lab.pasted == ["one", "two"] && lab.text == "mine")
    }

    @Test("A newer copy is never overwritten")
    func newerCopy() {
        let lab = PasteLab()
        lab.lab.copy("old")
        lab.paster.paste("saved", isPassword: false)
        lab.lab.copy("newer")
        lab.aSecondPasses()
        #expect(lab.text == "newer")
    }

    @Test(
        "A command never runs by itself",
        arguments: [
            ("make deploy\n", "make deploy"), ("make deploy\n   ", "make deploy"), ("a\nb\r\n\n", "a\nb"),
            ("ends in spaces  ", "ends in spaces  "), ("\n", ""), ("", ""),
        ])
    func lineBreaks(saved: String, pasted: String) {
        #expect(PasteRules.readyToPaste(saved) == pasted)
        let lab = PasteLab()
        lab.paster.paste(saved, isPassword: false)
        #expect(lab.text == pasted)
    }

    @Test("Without permission the item is copied")
    func copyOnly() {
        let lab = PasteLab()
        lab.lab.copy("old")
        lab.paster.copy("saved", isPassword: false)
        lab.aSecondPasses()
        #expect(lab.pasted.isEmpty && lab.text == "saved")
    }

    @Test("Nothing is pasted when no other app would get it")
    func noOtherApp() {
        #expect(PasteRules.reachesAnotherApp(200, tuck: 100))
        #expect(!PasteRules.reachesAnotherApp(100, tuck: 100))
        #expect(!PasteRules.reachesAnotherApp(nil, tuck: 100))
    }

    @Test("A pasted private item does not stay on the clipboard")
    func pastedPassword() {
        let lab = PasteLab()
        lab.clipboard.clearContents()
        lab.paster.paste("made-up", isPassword: true)
        #expect(lab.clipboard.isMarkedAsPassword)
        lab.aSecondPasses()
        #expect(lab.text == nil)
    }

    @Test("A copied private item is cleared after a while")
    func copiedPassword() {
        let lab = PasteLab()
        lab.paster.copy("made-up", isPassword: true)
        #expect(lab.text == "made-up" && lab.clipboard.isMarkedAsPassword)
        lab.pass(89)
        #expect(lab.text == "made-up")
        lab.pass(1)
        #expect(lab.text == nil)

        // Something newer stays.
        lab.paster.copy("made-up", isPassword: true)
        lab.lab.copy("newer")
        lab.pass(90)
        #expect(lab.text == "newer")

        // A second one gets its full time.
        lab.paster.copy("made-up", isPassword: true)
        lab.pass(60)
        lab.paster.copy("made-up-2", isPassword: true)
        lab.pass(60)
        #expect(lab.text == "made-up-2")
        // A paste in between puts it back, and it still goes in time.
        lab.paster.paste("saved", isPassword: false)
        lab.pass(1)
        #expect(lab.text == "made-up-2")
        lab.pass(28.5)
        lab.paster.paste("saved", isPassword: false)
        lab.pass(1)
        #expect(lab.text == nil)

        lab.paster.copy("made-up", isPassword: true)
        lab.paster.finish()
        #expect(lab.text == nil)
        lab.paster.copy("normal", isPassword: false)
        lab.paster.finish()
        lab.pass(90)
        #expect(lab.text == "normal")
    }

    @Test("The row says that an item was copied")
    func copiedMark() throws {
        let list = try ListLab()
        let id = list.item("C").id
        list.model.markCopied(id)
        #expect(list.model.mark?.id == id && list.model.mark?.text == "Copied" && list.highlighted == "C")
        list.model.closed()
        #expect(list.model.mark == nil)
    }

    @Test("What Tuck copies stays on this Mac")
    func thisMacOnly() {
        let lab = PasteLab()
        lab.lab.copy("mine")
        lab.paster.paste("saved", isPassword: false)
        lab.aSecondPasses()
        #expect(lab.options == [.currentHostOnly, []])  // My own copy goes back as it was.

        lab.options = []
        lab.paster.copy("left by Tuck", isPassword: false)
        lab.paster.paste("saved", isPassword: false)
        lab.aSecondPasses()
        #expect(lab.options == [.currentHostOnly, .currentHostOnly, .currentHostOnly])
        #expect(lab.text == "left by Tuck")
    }

    @Test("Quitting puts my clipboard back first")
    func quitting() {
        let lab = PasteLab()
        lab.lab.copy("mine")
        lab.paster.paste("saved", isPassword: false)
        lab.paster.finish()
        #expect(lab.text == "mine")
    }
}
