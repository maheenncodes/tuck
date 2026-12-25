import Testing
import TuckCore

@Suite struct ChangeTests {
    @Test("Editing from the keyboard")
    func commandE() throws {
        let list = try ListLab()
        list.press(.down)
        list.press(.character("e"), command: true)
        #expect(list.actions == [.edit(list.item("B"))])
        #expect(!list.press(.character("e")))  // A plain "e" is for the search.
    }

    @Test("Editing changes the item in place")
    func inPlace() throws {
        let lab = Lab()
        try lab.addTexts("A", "B", "C")
        let editor = lab.editor(.edit(lab.library.items[1]))
        editor.name = "New name"
        editor.text = "new text"
        #expect(editor.save() == lab.library.items[1].id)
        #expect(lab.names == ["A", "New name", "C"] && lab.library.items[1].body == "new text")
        // Renaming alone keeps the text.
        try lab.library.update(id: lab.library.items[1].id, name: "Again", text: nil, type: .text)
        #expect(lab.library.items[1].body == "new text")
    }

    @Test("Cancelling an edit brings me back to my search")
    func cancelling() throws {
        let list = try ListLab(["Proxy 1", "Other", "Proxy 2"])
        list.model.query = "proxy"
        list.press(.down)
        let (query, id) = (list.model.query, list.model.highlightedID)
        list.model.closed()
        list.model.opened(pointer: .zero, query: query, highlight: id)
        #expect(list.model.query == "proxy" && list.highlighted == "Proxy 2")
    }

    @Test("Deleting from the keyboard")
    func deleting() throws {
        let list = try ListLab()
        list.press(.down)
        list.press(.delete, command: true)
        #expect(list.lab.names == ["A", "C", "D"] && list.highlighted == "C")
        #expect(list.model.notice?.text == "Deleted B")
    }

    @Test("⌘⌫ edits the search while I am searching")
    func deletingInSearch() throws {
        let list = try ListLab()
        list.model.query = "a"
        #expect(!list.press(.delete, command: true))
        #expect(list.lab.names.count == 4)
    }

    @Test("Undo puts an item back where it was")
    func undo() throws {
        let list = try ListLab()
        list.model.delete(list.item("B"))
        list.press(.character("z"), command: true)
        #expect(list.lab.names == ["A", "B", "C", "D"] && list.highlighted == "B")
        #expect(list.model.notice == nil)
        #expect(!list.press(.character("z"), command: true))  // Now it undoes typing in the search field.
    }

    @Test("Undo covers the last delete only")
    func lastOnly() throws {
        let list = try ListLab()
        list.model.delete(list.item("A"))
        list.model.delete(list.item("B"))
        list.model.undo()
        list.model.undo()
        #expect(list.lab.names == ["B", "C", "D"])
    }
}
