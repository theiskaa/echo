import EchoModel
import EchoWire
import Foundation
import Testing

@testable import EchoFront

struct KeyRowEditingTests {
  private let standard = KeyRowChoice()

  @Test("a key moved to another part, or added from none, goes before the key given there, or to its end")
  func moveAcross() {
    let moved = KeyRowEditing.apply(.move(.tab, to: .more, before: nil), to: standard)
    #expect(moved.row.more.last == .tab)
    #expect(!moved.row.middle.contains(.tab))
    let added = KeyRowEditing.apply(.move(.space, to: .middle, before: .tab), to: standard)
    #expect(added.row.middle.prefix(3) == [.escape, .space, .tab])
  }

  @Test("a key moved within its part goes before the key given, or to its end, and before itself stays")
  func moveWithin() {
    let later = KeyRowEditing.apply(.move(.escape, to: .middle, before: .option), to: standard)
    #expect(later.row.middle == [.tab, .control, .escape, .option, .command, .shift, .paste])
    let last = KeyRowEditing.apply(.move(.escape, to: .middle, before: nil), to: standard)
    #expect(last.row.middle == [.tab, .control, .option, .command, .shift, .paste, .escape])
    #expect(KeyRowEditing.apply(.move(.escape, to: .middle, before: .escape), to: standard) == standard)
  }

  @Test("the left card takes two keys at most beside Actions, and its own still move there")
  func leftFull() {
    let escape = KeyRowEditing.apply(.move(.escape, to: .left, before: .palette), to: standard)
    let two = KeyRowEditing.apply(.move(.command, to: .left, before: nil), to: escape)
    #expect(two.row.left == [.escape, .palette, .command])
    #expect(KeyRowEditing.apply(.move(.tab, to: .left, before: nil), to: two) == two)
    let turned = KeyRowEditing.apply(.move(.command, to: .left, before: .escape), to: two)
    #expect(turned.row.left == [.command, .escape, .palette])
    let one = KeyRowEditing.apply(.move(.command, to: .middle, before: nil), to: two)
    #expect(KeyRowEditing.apply(.move(.tab, to: .left, before: nil), to: one).row.left == [.escape, .palette, .tab])
  }

  @Test("Actions moves as any key, back to a full left card too, and taken off another part it goes back there")
  func actionsStays() {
    #expect(KeyRowEditing.apply(.remove(.palette), to: standard) == standard)
    var choice = KeyRowEditing.apply(.move(.palette, to: .middle, before: .escape), to: standard)
    #expect(choice.row.left.isEmpty)
    #expect(choice.row.middle.first == .palette)
    #expect(KeyRowEditing.apply(.remove(.palette), to: choice) == standard)
    for key in [KeyRowKey.escape, .tab] {
      choice = KeyRowEditing.apply(.move(key, to: .left, before: nil), to: choice)
    }
    let back = KeyRowEditing.apply(.move(.palette, to: .left, before: nil), to: choice)
    #expect(back.row.left == [.escape, .tab, .palette])
  }

  @Test("a key steps up or down its part, and not past either end")
  func step() {
    let down = KeyRowEditing.apply(.step(.escape, 1), to: standard)
    #expect(down.row.middle.prefix(2) == [.tab, .escape])
    #expect(KeyRowEditing.apply(.step(.escape, -1), to: standard) == standard)
  }

  @Test("a key removed goes back to Add")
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
    let moved = KeyRowEditing.apply(.move(.shortcut("a"), to: .more, before: nil), to: saved)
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

  @Test("full screen's sides have the row's keys and follow it until they are changed, and again once reset")
  func sidesFollow() {
    let row = KeyRowEditing.apply(.move(.tab, to: .left, before: nil), to: standard)
    #expect(row.row(at: .sides).left == [.palette])
    #expect(row.row(at: .sides).middle == [.tab] + row.row.middle)
    let changed = KeyRowEditing.apply(.move(.tab, to: .left, before: nil), to: row, at: .sides)
    #expect(changed.row == row.row && changed.row(at: .sides).left == [.palette, .tab])
    let later = KeyRowEditing.apply(.remove(.escape), to: changed)
    #expect(later.row(at: .sides) == changed.row(at: .sides))
    #expect(KeyRowEditing.apply(.reset, to: changed, at: .sides) == row)
    #expect(KeyRowEditing.apply(.reset, to: changed).sides == changed.sides)
  }

  @Test("a shortcut made for full screen's sides joins the keys there alone, and one deleted leaves them too")
  func sidesShortcut() {
    let shortcut = RowShortcut(id: "a", name: "", modifiers: .command, key: .left)
    let saved = KeyRowEditing.save(shortcut, in: standard, at: .sides)
    #expect(saved.row(at: .sides).middle.last == .shortcut("a") && saved.row == standard.row)
    #expect(KeyRowEditing.delete("a", in: saved) == standard)
  }

  @Test("Actions stands first with full screen's tools: no key is dropped or steps before it, as one may on the row")
  func sidesActionsFirst() {
    let placed = KeyRowEditing.apply(.move(.tab, to: .left, before: .palette), to: standard, at: .sides)
    #expect(placed.row(at: .sides).left == [.palette, .tab])
    #expect(KeyRowEditing.apply(.step(.tab, -1), to: placed, at: .sides) == placed)
    #expect(KeyRowEditing.apply(.step(.palette, 1), to: placed, at: .sides) == placed)
    let row = KeyRowEditing.apply(.move(.tab, to: .left, before: .palette), to: standard)
    #expect(row.row.left == [.tab, .palette])
  }
}
