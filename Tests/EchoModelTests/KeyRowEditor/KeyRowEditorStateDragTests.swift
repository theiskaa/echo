import EchoModel
import Testing

struct KeyRowEditorStateDragTests {
  private let editor = KeyRowEditorState.sample()

  @Test("while a key is dragged only its own part and those that take it make room, and none dragged, all do")
  func partsMakeRoom() {
    let full = KeyRowEditorState.sample(leftTakes: false)
    let room = { (key: KeyRowKey) in
      full.parts.map { full.makesRoom($0, for: full.lifted(key, isOut: false)) }
    }
    #expect(full.parts.allSatisfy { full.makesRoom($0, for: nil) })
    #expect(room(.tab) == [true, true, true])
    #expect(room(.escape) == [false, true, true])
    #expect(room(.space) == [false, true, true])
  }

  @Test("the keys that make room shake while the finger holds one, and rest once it lets go")
  func partsShake() {
    let full = KeyRowEditorState.sample(leftTakes: false)
    var drag = full.lifted(.escape, isOut: false)
    #expect(full.parts.map { full.shakes($0, during: nil) } == [false, false, false])
    #expect(full.parts.map { full.shakes($0, during: drag) } == [false, true, true])
    drag.isHeld = false
    #expect(full.parts.map { full.shakes($0, during: drag) } == [false, false, false])
  }

  @Test("under Add only the group a key was lifted from makes room for it, and none does for a key of the row")
  func groupsMakeRoom() {
    let room = { (key: KeyRowKey) in
      editor.groups.map { editor.makesRoom($0, for: editor.lifted(key, isOut: true)) }
    }
    #expect(editor.groups.allSatisfy { editor.makesRoom($0, for: nil) })
    #expect(room(.space) == [true, false])
    #expect(room(.escape) == [false, false])
  }

  @Test("a key let go over the row stands before the next one there, or last, and let go off the row it leaves it")
  func letGo() {
    let over = editor.lifted(.control, isOut: false)
    let toLeft = over.letGo(.control, on: .part(.left), before: .key(.tab))
    #expect(toLeft == .move(.control, to: .left, before: .tab))
    let last = over.letGo(.control, on: .part(.left), before: .empty(.left))
    #expect(last == .move(.control, to: .left, before: nil))
    let off = editor.lifted(.control, isOut: true)
    #expect(off.letGo(.control, on: .part(.left), before: .key(.tab)) == .remove(.control))
  }

  @Test("while the finger is off the row its parts go by another name, so the place last opened there closes")
  func partsClose() {
    #expect(editor.shelf(.left, during: nil) == .part(.left))
    #expect(editor.shelf(.left, during: editor.lifted(.control, isOut: false)) == .part(.left))
    #expect(editor.shelf(.left, during: editor.lifted(.control, isOut: true)) == .closed(.left))
  }

  @Test("a part's empty place stands after its keys, and a full one has none")
  func emptyPlace() {
    #expect(editor.parts[0].slots.map(\.id) == [.key(.tab), .empty(.left)])
    #expect(KeyRowEditorState.sample(leftTakes: false).parts[0].slots.map(\.id) == [.key(.tab)])
  }
}
