import EchoModel
import Testing

struct KeyRowEditorStateDropTests {
  private let editor = KeyRowEditorState.sample()

  private func dragged(_ key: KeyRowKey) -> String {
    KeyRowEditorState.Row.sample(key, in: nil).dragged
  }

  @Test("a key let go on another of its part takes that key's place, to either side, and on the part's end goes last")
  func takesThePlaceInItsPart() {
    let drops: [(key: KeyRowKey, over: KeyRowKey?, before: KeyRowKey?)] = [
      (.command, .escape, .escape), (.escape, .control, .command), (.escape, .command, nil),
      (.control, .escape, .escape), (.escape, nil, nil),
    ]
    for (key, over, before) in drops {
      #expect(editor.dropped(dragged(key), on: .middle, over: over) == .move(key, to: .middle, before: before))
    }
  }

  @Test("a key from another part, or one to add, goes before the key it is let go on, or last")
  func joinsAnotherPart() {
    #expect(editor.dropped(dragged(.home), on: .middle, over: nil) == .move(.home, to: .middle, before: nil))
    #expect(editor.dropped(dragged(.home), on: .middle, over: .control) == .move(.home, to: .middle, before: .control))
    #expect(editor.dropped(dragged(.space), on: .more, over: .home) == .move(.space, to: .more, before: .home))
  }

  @Test("a key let go where it stands, on a part with no room for it, or off a row it isn't on does nothing")
  func staysWhereNothingChanges() {
    #expect(editor.dropped(dragged(.control), on: .middle, over: .control) == nil)
    #expect(editor.dropped(dragged(.command), on: .middle, over: nil) == nil)
    let full = KeyRowEditorState.sample(leftTakes: false)
    #expect(full.dropped(dragged(.home), on: .left, over: .tab) == nil)
    #expect(editor.droppedOut(dragged(.space)) == nil)
  }

  @Test("only a key of this page is dropped, not one of the right card, which stays, nor other text")
  func otherTextIsNoKey() {
    #expect(editor.droppedOut(dragged(.control)) == .remove(.control))
    for text in [dragged(.more), "control"] {
      #expect(editor.dropped(text, on: .middle, over: nil) == nil)
      #expect(editor.droppedOut(text) == nil)
    }
  }
}
