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

  @Test("while a key is dragged the keys that make room for it shake, and none dragged, none do")
  func partsShake() {
    let full = KeyRowEditorState.sample(leftTakes: false)
    let drag = full.lifted(.escape, isOut: false)
    #expect(full.parts.map { full.shakes($0, during: drag) } == [false, true, true])
    #expect(full.parts.map { full.shakes($0, during: nil) } == [false, false, false])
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

  @Test("held off the row, a key of the row is leaving it, and one from Add has only left its place there")
  func leaves() {
    #expect(editor.lifted(.control, isOut: true).isLeaving)
    #expect(editor.lifted(.control, isOut: true).fromAdd == nil)
    #expect(!editor.lifted(.control, isOut: false).isLeaving)
    #expect(!editor.lifted(.space, isOut: true).isLeaving)
    #expect(editor.lifted(.space, isOut: true).fromAdd == .space)
  }

  @Test("a part's empty place stands after its keys, and a full one has none")
  func emptyPlace() {
    let full = KeyRowEditorState.sample(leftTakes: false)
    #expect(slots(editor.parts[0], during: nil) == [.key(.tab), .empty(.left)])
    #expect(slots(full.parts[0], during: nil) == [.key(.tab)])
  }

  @Test("let go off the row, a key that never leaves it goes by another name there, so it is in sight at once")
  func neverLeaves() {
    var left = editor.parts[0]
    left.rows[0].removable = false
    var drag = editor.lifted(.tab, isOut: true)
    #expect(slots(left, during: drag) == [.key(.tab), .empty(.left)])
    drag.isLetGo = true
    #expect(slots(left, during: drag) == [.kept(.tab), .empty(.left)])
    #expect(slots(editor.parts[0], during: drag) == [.key(.tab), .empty(.left)])
  }

  private func slots(
    _ part: KeyRowEditorState.Part,
    during drag: KeyRowEditorState.Drag?
  ) -> [KeyRowEditorState.Slot.ID] {
    part.slots(during: drag)
      .map(\.id)
  }
}
