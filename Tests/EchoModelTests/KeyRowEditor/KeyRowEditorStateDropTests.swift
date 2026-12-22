import EchoModel
import Foundation
import Testing

struct KeyRowEditorStateDropTests {
  private func row(_ key: KeyRowKey, in part: KeyRowPart?, leftTakes: Bool = true) -> KeyRowEditorState.Row {
    KeyRowEditorState.Row(
      key: key,
      cap: KeyRowCap(key: key, face: .word("k"), name: "k"),
      spoken: "k",
      removable: part != nil,
      places: KeyRowPart.allCases
        .filter { $0 != part }
        .map { KeyRowEditorState.Place(title: "t", part: $0, isEnabled: $0 != .left || leftTakes) }
    )
  }

  // Tab on the left, esc, ⌃ and ⌘ in the middle, home among the favorites, and space to add.
  private func editor(leftTakes: Bool = true) -> KeyRowEditorState {
    let part = { (part: KeyRowPart, keys: [KeyRowKey]) in
      KeyRowEditorState.Part(
        part: part,
        title: "t",
        footnote: "f",
        rows: keys.map { row($0, in: part, leftTakes: leftTakes) }
      )
    }
    return KeyRowEditorState(
      title: "t",
      yourKeys: "y",
      parts: [part(.left, [.tab]), part(.middle, [.escape, .control, .command]), part(.more, [.home])],
      rightTitle: "r",
      right: [row(.more, in: nil)],
      rightFootnote: "f",
      arrows: SwitchRowState(title: "a", detail: nil, isOn: true),
      dragHint: "d",
      addTitle: "a",
      groups: [KeyRowEditorState.Group(title: "g", rows: [row(.space, in: nil, leftTakes: leftTakes)])],
      newShortcut: "n",
      words: KeyRowEditorState.Words(remove: "r", moveUp: "u", moveDown: "d"),
      reset: "r",
      resetQuestion: QuestionState(title: "t", message: "m", confirm: "c", cancel: "x")
    )
  }

  private func dragged(_ key: KeyRowKey) -> String {
    row(key, in: nil).dragged
  }

  @Test("a key let go on another of its part takes that key's place, to either side, and on the part's end goes last")
  func movesInItsPart() {
    let editor = editor()
    #expect(editor.dropped(dragged(.command), on: .middle, before: .escape) == [.reorder(.middle, [2], 0)])
    #expect(editor.dropped(dragged(.escape), on: .middle, before: .control) == [.reorder(.middle, [0], 2)])
    #expect(editor.dropped(dragged(.escape), on: .middle, before: .command) == [.reorder(.middle, [0], 3)])
    #expect(editor.dropped(dragged(.control), on: .middle, before: .escape) == [.reorder(.middle, [1], 0)])
    #expect(editor.dropped(dragged(.escape), on: .middle, before: nil) == [.reorder(.middle, [0], 3)])
  }

  @Test("a key let go on itself, or last at its own part's end, does nothing")
  func staysWhereItStands() {
    let editor = editor()
    #expect(editor.dropped(dragged(.control), on: .middle, before: .control).isEmpty)
    #expect(editor.dropped(dragged(.command), on: .middle, before: nil).isEmpty)
  }

  @Test("a key from another part, or one to add, joins the part it is let go on, before the key under it or last")
  func joinsAnotherPart() {
    let editor = editor()
    #expect(editor.dropped(dragged(.home), on: .middle, before: nil) == [.place(.home, .middle)])
    let before = editor.dropped(dragged(.home), on: .middle, before: .control)
    #expect(before == [.place(.home, .middle), .reorder(.middle, [3], 1)])
    let added = editor.dropped(dragged(.space), on: .more, before: .home)
    #expect(added == [.place(.space, .more), .reorder(.more, [1], 0)])
  }

  @Test("a part with no room takes no key from elsewhere, and still lets its own keys move")
  func fullPart() {
    let full = editor(leftTakes: false)
    #expect(full.dropped(dragged(.escape), on: .left, before: nil).isEmpty)
    #expect(full.dropped(dragged(.space), on: .left, before: .tab).isEmpty)
    #expect(full.dropped(dragged(.escape), on: .middle, before: nil) == [.reorder(.middle, [0], 3)])
  }

  @Test("a key of a part dragged out leaves the row, and a key to add, one that can't be removed or other text stays")
  func draggedOut() {
    var editor = editor()
    #expect(editor.droppedOut(dragged(.control)) == [.remove(.control)])
    #expect(editor.droppedOut(dragged(.space)).isEmpty)
    #expect(editor.droppedOut("control").isEmpty)
    #expect(editor.dropped("control", on: .middle, before: nil).isEmpty)
    editor.parts[1].rows[1].removable = false
    #expect(editor.droppedOut(dragged(.control)).isEmpty)
  }

  @Test("the page knows its own keys' drags, of a part or to add, from a right card's key and from other text")
  func holdsItsKeys() {
    let editor = editor()
    #expect(editor.holds(dragged(.control)))
    #expect(editor.holds(dragged(.space)))
    #expect(!editor.holds(dragged(.more)))
    #expect(!editor.holds("control"))
  }
}
