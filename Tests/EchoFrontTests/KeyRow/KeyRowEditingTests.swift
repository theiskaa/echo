import EchoModel
import EchoWire
import Foundation
import Testing

@testable import EchoFront

struct KeyRowEditingTests {
  private let standard = KeyRowChoice()

  @Test("a key moved to another part goes to its end, and one added from no part does too")
  func place() {
    let moved = KeyRowEditing.apply(.place(.tab, .more), to: standard)
    #expect(moved.row.more.last == .tab)
    #expect(!moved.row.middle.contains(.tab))
    let added = KeyRowEditing.apply(.place(.space, .middle), to: standard)
    #expect(added.row.middle.last == .space)
  }

  @Test("the left card takes two keys at most")
  func leftFull() {
    let escape = KeyRowEditing.apply(.place(.escape, .left), to: standard)
    let two = KeyRowEditing.apply(.place(.command, .left), to: escape)
    #expect(two.row.left == [.escape, .command])
    #expect(KeyRowEditing.apply(.place(.tab, .left), to: two) == two)
    let one = KeyRowEditing.apply(.place(.command, .middle), to: two)
    #expect(KeyRowEditing.apply(.place(.tab, .left), to: one).row.left == [.escape, .tab])
  }

  @Test("keys dragged move within their part")
  func reorder() {
    let moved = KeyRowEditing.apply(.reorder(.middle, IndexSet(integer: 0), 3), to: standard)
    #expect(moved.row.middle == [.tab, .control, .escape, .option, .shift, .command, .paste])
    let first = KeyRowEditing.apply(.reorder(.middle, IndexSet([1, 3]), 0), to: standard)
    #expect(first.row.middle == [.tab, .option, .escape, .control, .shift, .command, .paste])
    let last = KeyRowEditing.apply(.reorder(.middle, IndexSet([0, 2]), 7), to: standard)
    #expect(last.row.middle == [.tab, .option, .shift, .command, .paste, .escape, .control])
  }

  @Test("a key steps up or down its part, and not past either end")
  func step() {
    let down = KeyRowEditing.apply(.step(.escape, 1), to: standard)
    #expect(down.row.middle.prefix(2) == [.tab, .escape])
    #expect(KeyRowEditing.apply(.step(.escape, -1), to: standard) == standard)
  }

  @Test("a key removed goes back to Add Keys")
  func remove() {
    let removed = KeyRowEditing.apply(.remove(.tab), to: standard)
    #expect(!removed.row.placed.contains(.tab))
  }

  @Test("a change that leaves the row as it was keeps the standard row")
  func backToStandard() {
    let hidden = KeyRowEditing.apply(.arrows(false), to: standard)
    #expect(hidden.arrangement != nil)
    #expect(KeyRowEditing.apply(.arrows(true), to: hidden).arrangement == nil)
  }

  @Test("Reset puts the standard row back and keeps the person's shortcuts")
  func reset() {
    let shortcut = RowShortcut(id: "a", name: "", modifiers: .command, key: .left)
    let edited = KeyRowEditing.save(shortcut, in: KeyRowEditing.apply(.remove(.tab), to: standard))
    let reset = KeyRowEditing.apply(.reset, to: edited)
    #expect(reset.arrangement == nil)
    #expect(reset.shortcuts == [shortcut])
  }

  @Test("a new shortcut goes to the middle's end, and an edited one stays where it stands")
  func save() {
    let shortcut = RowShortcut(id: "a", name: "", modifiers: .command, key: .left)
    let saved = KeyRowEditing.save(shortcut, in: standard)
    #expect(saved.row.middle.last == .shortcut("a"))
    let moved = KeyRowEditing.apply(.place(.shortcut("a"), .more), to: saved)
    var renamed = shortcut
    renamed.name = "Start"
    let again = KeyRowEditing.save(renamed, in: moved)
    #expect(again.row.more.last == .shortcut("a"))
    #expect(again.shortcuts == [renamed])
  }

  @Test("a shortcut deleted leaves the row too")
  func delete() {
    let shortcut = RowShortcut(id: "a", name: "", modifiers: .command, key: .left)
    let deleted = KeyRowEditing.delete("a", in: KeyRowEditing.save(shortcut, in: standard))
    #expect(deleted.shortcuts.isEmpty)
    #expect(deleted.arrangement == nil)
  }

  @Test("a command switched on joins the panel in its order, and switched off leaves it")
  func commands() {
    let quit = KeyRowEditing.apply(.command(.quitApp, true), to: standard)
    #expect(quit.panelCommands == KeyRowCommands.standard + [.quitApp])
    let noUndo = KeyRowEditing.apply(.command(.undo, false), to: quit)
    #expect(noUndo.panelCommands.first == .redo)
    let noQuit = KeyRowEditing.apply(.command(.quitApp, false), to: noUndo)
    let back = KeyRowEditing.apply(.command(.undo, true), to: noQuit)
    #expect(back.commands == nil)
  }

  @Test("Reset to Default puts the standard commands back")
  func resetCommands() {
    let quit = KeyRowEditing.apply(.command(.quitApp, true), to: standard)
    #expect(KeyRowEditing.apply(.reset, to: quit).panelCommands == KeyRowCommands.standard)
  }
}
