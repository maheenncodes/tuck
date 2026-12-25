import CoreGraphics
import Testing
import TuckCore

@Suite struct FindTests {
    @Test("An empty list invites me to add an item")
    func firstUse() throws {
        let list = try ListLab([])
        #expect(list.model.isEmpty)
        list.press(.enter)
        #expect(list.actions == [.add(name: "")])
    }

    // MARK: Searching

    private let items = [
        SavedItem(name: "Server login", type: .command, body: "ssh -J proxy deploy@server.example.com"),
        SavedItem(name: "Old webproxy notes", type: .text, body: "x"),
        SavedItem(name: "Start proxy", type: .command, body: "ssh -N host"),
        SavedItem(name: "Proxy docs", type: .link, body: "https://example.com"),
        SavedItem(name: "Café menu", type: .text, body: "x"),
    ]

    @Test("Without a search I see the order I saved in")
    func savedOrder() { #expect(Search.find(" ", in: items) == items) }

    @Test("Name matches come before content matches")
    func ranking() {
        let names = Search.find("proxy", in: items).map(\.name)
        #expect(names == ["Proxy docs", "Start proxy", "Old webproxy notes", "Server login"])
    }

    @Test("Search ignores capitals and accents")
    func capitalsAndAccents() {
        #expect(Search.find("cafe", in: items).map(\.name) == ["Café menu"])
        #expect(Search.find("SERVER.EX", in: items).map(\.name) == ["Server login"])
    }

    @Test("Nothing found offers to save it")
    func nothingFound() throws {
        let list = try ListLab()
        list.model.query = " vpn "
        #expect(list.model.foundNothing)
        list.press(.enter)
        #expect(list.actions == [.add(name: "vpn")])
    }

    // MARK: The highlight

    @Test("Arrow keys move the highlight and wrap around")
    func arrowKeys() throws {
        let list = try ListLab()
        let focusCount = list.model.focusCount
        for expected in ["B", "C", "D", "A"] {
            list.press(.down)
            #expect(list.highlighted == expected)
        }
        list.press(.up)
        #expect(list.highlighted == "D")
        #expect(list.model.focusCount == focusCount + 5)  // The search field has the keyboard each time.
    }

    @Test("A new search highlights the best match")
    func newSearch() throws {
        let list = try ListLab(["Old proxy", "Proxy"])
        list.press(.down)
        list.model.query = "proxy"
        #expect(list.highlighted == "Proxy")
    }

    @Test("A resting pointer does not move the highlight")
    func restingPointer() throws {
        let list = try ListLab()
        let place = CGPoint(x: 5, y: 5)
        list.model.opened(pointer: place)
        list.model.pointerMoved(to: place, over: list.item("C").id)
        #expect(list.highlighted == "A")
        list.model.pointerMoved(to: CGPoint(x: 6, y: 5), over: list.item("C").id)
        #expect(list.highlighted == "C")
    }

    // MARK: Where the list opens

    private let screen = CGRect(x: 0, y: 0, width: 1440, height: 870)
    /// A display to the left of the main one.
    private let secondScreen = CGRect(x: -1920, y: -200, width: 1920, height: 1055)

    @Test("The list opens just below the text cursor")
    func below() {
        let cursor = CGRect(x: 300, y: 700, width: 1, height: 18)
        #expect(!Placement.opensAbove(cursor, tallest: 500, on: screen))
        let size = CGSize(width: 360, height: 500)
        let frame = Placement.frame(size, nextTo: cursor, above: false, on: screen)
        #expect(frame.minX == 300 && frame.maxY == cursor.minY - Placement.gap)
    }

    @Test("The list opens above when there is no room below")
    func above() {
        let cursor = CGRect(x: 300, y: 80, width: 1, height: 18)
        #expect(Placement.opensAbove(cursor, tallest: 500, on: screen))
        let size = CGSize(width: 360, height: 500)
        let frame = Placement.frame(size, nextTo: cursor, above: true, on: screen)
        #expect(frame.minY == cursor.maxY + Placement.gap)
    }

    @Test("The list is always fully on screen", arguments: [120.0, 500, 2000])
    func onScreen(height: Double) {
        for screen in [screen, secondScreen] {
            for x in stride(from: screen.minX, through: screen.maxX, by: 60) {
                for y in stride(from: screen.minY, through: screen.maxY, by: 60) {
                    let cursor = CGRect(x: x, y: y, width: 1, height: 16)
                    let above = Placement.opensAbove(cursor, tallest: 500, on: screen)
                    let size = CGSize(width: 360, height: height)
                    #expect(screen.contains(Placement.frame(size, nextTo: cursor, above: above, on: screen)))
                }
            }
        }
    }

    @Test("The pointer is used when the text cursor cannot be found")
    func uselessCursor() {
        let real = CGRect(x: 50, y: 50, width: 0, height: 16)
        let farAway = CGRect(x: 9000, y: 10, width: 1, height: 16)
        #expect(Placement.usable(real, screens: [screen]) == real)
        for cursor in [nil, .zero, farAway] { #expect(Placement.usable(cursor, screens: [screen]) == nil) }
    }
}
