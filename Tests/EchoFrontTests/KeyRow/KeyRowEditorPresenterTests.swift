import EchoModel
import EchoWire
import Testing

@testable import EchoFront

struct KeyRowEditorPresenterTests {
  private func state(_ choice: KeyRowChoice = KeyRowChoice()) -> KeyRowEditorState {
    KeyRowEditorPresenter.state(choice)
  }

  @Test("the parts list the left card's keys, the middle's and the favorites, in the row's order, with what each is")
  func parts() {
    let editor = state()
    #expect(editor.yourKeys == "Your keys")
    #expect(editor.parts.map(\.part) == [.left, .middle, .more])
    #expect(editor.parts[0].rows.isEmpty)
    #expect(editor.parts[1].rows.map(\.key) == KeyRowCatalog.standard.middle)
    #expect(editor.parts.map(\.title) == ["Left", "Middle", "Favorites"])
    #expect(editor.parts.map(\.footnote) == ["Always there", "Scrolls", "Behind More"])
    #expect(editor.parts[2].rows.map(\.key) == KeyRowCatalog.standard.more)
    #expect(editor.dragHint == "Drag a key to move it. Drag it out to remove it.")
  }

  @Test("Actions leads the left card, to move but never to take off or add, until the person places it elsewhere")
  func actionsLead() throws {
    let editor = state()
    let lead = try #require(editor.parts[0].lead)
    #expect(lead.key == .palette)
    #expect(lead.spoken == "Actions, Left")
    #expect(!lead.removable)
    #expect(lead.places.map(\.title) == ["Move to Middle", "Move to Favorites"])
    let others = editor.parts.dropFirst()
    #expect(others.allSatisfy { $0.lead == nil })
    let moved = state(KeyRowEditing.apply(.place(.palette, .middle), to: KeyRowChoice()))
    #expect(moved.parts[0].lead == nil)
    #expect(moved.parts[1].rows.last?.key == .palette)
    #expect(moved.parts[1].rows.last?.removable == true)
    let added = moved.groups.flatMap(\.rows)
    #expect(!added.contains { $0.key == .palette })
  }

  @Test("a key reads its name and its part, and can be removed")
  func rows() throws {
    let parts = state().parts
    let middle = try #require(parts.first { $0.part == .middle })
    let shift = try #require(middle.rows.first { $0.key == .shift })
    #expect(shift.spoken == "Shift, Middle")
    #expect(shift.removable)
  }

  @Test("while the left card holds two keys Move to Left is off and the card shows no empty place")
  func leftFull() throws {
    let row = KeyRowArrangement(left: [.escape, .command], middle: [.shift], more: [], arrows: true)
    let full = state(KeyRowChoice(arrangement: row))
    let shift = try #require(full.parts[1].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.title) == ["Move to Left", "Move to Favorites"])
    #expect(shift.places.map(\.isEnabled) == [false, true])
    #expect(full.parts.map(\.takesMore) == [false, true, true])
    let standard = state()
    #expect(standard.parts.map(\.takesMore) == [true, true, true])
  }

  @Test("on the standard row a key can move to the free left end")
  func leftFree() throws {
    let shift = try #require(state().parts[1].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.isEnabled) == [true, true])
  }

  @Test("Add lists the keys in no part, in their groups, the person's shortcuts last, and leaves out a group with none")
  func addKeys() throws {
    let shortcut = RowShortcut(id: "a", name: "Word Left", modifiers: .option, key: .left)
    let choice = KeyRowChoice(shortcuts: [shortcut])
    let groups = state(choice).groups
    #expect(state(choice).addTitle == "Add")
    #expect(groups.map(\.title) == ["Keys", "Moving", "Function Keys", "Commands", "Mac", "Your Shortcuts"])
    #expect(groups[0].rows.map(\.key) == [.space, .returnKey, .delete])
    #expect(groups[0].rows[0].places.map(\.title) == ["Add to Left", "Add to Middle", "Add to Favorites"])
    #expect(
      groups[3].rows.map(\.key)
        == [
          .redo, .cut, .paste, .save, .newTab, .closeWindow, .minimize, .hideApp, .screenshotToolbar, .commandB,
          .quitApp,
        ]
        .map(KeyRowKey.macCommand)
    )
    #expect(groups.last?.rows.map(\.key) == [.shortcut("a")])
    #expect(groups.last?.rows.first?.edit == "Edit Shortcut…")
    let standard = state()
    #expect(standard.groups.last?.title == "Mac")
    #expect(standard.newShortcut == "New Shortcut…")
  }

  @Test(
    "the arrows' switch follows the row, and the right card shows the keys that stay: More, the arrows, the keyboard"
  )
  func right() {
    let hidden = state(KeyRowEditing.apply(.arrows(false), to: KeyRowChoice()))
    let shown = state()
    #expect(!hidden.arrows.isOn)
    #expect(hidden.right.map(\.key) == [.more, .keyboard])
    #expect(shown.arrows.isOn)
    #expect(shown.right.map(\.key) == [.more, .arrows, .keyboard])
    #expect(shown.right.map(\.spoken) == ["More Keys, Right", "Arrows, Right", "Show Keyboard, Right"])
    #expect(shown.right.allSatisfy { !$0.removable && $0.places.isEmpty })
    #expect(shown.rightFootnote == "Always there")
  }

  @Test("every key's drag names it alone, among the keys of the parts and every key to add")
  func dragsAreDistinct() {
    let shortcuts = [
      RowShortcut(id: "a", name: "Word Left", modifiers: .option, key: .left),
      RowShortcut(id: "b", name: "Word Left", modifiers: .option, key: .left),
    ]
    let editor = state(KeyRowChoice(shortcuts: shortcuts))
    let rows = editor.parts.flatMap(\.rows) + editor.groups.flatMap(\.rows)
    #expect(rows.count > KeyRowCatalog.standard.middle.count + shortcuts.count)
    #expect(Set(rows.map(\.dragged)).count == rows.count)
  }

  @Test("a key dragged onto another takes its place, from its own part, another part or the keys to add")
  func droppedKeyLands() throws {
    let row = KeyRowArrangement(left: [.tab], middle: [.escape, .control, .command], more: [.home], arrows: true)
    var choice = KeyRowChoice(arrangement: row)
    let drop = { (key: KeyRowKey, part: KeyRowPart, before: KeyRowKey?) in
      let editor = state(choice)
      let rows = editor.parts.flatMap(\.rows) + editor.groups.flatMap(\.rows)
      let dragged = try #require(rows.first { $0.key == key })
      for change in editor.dropped(dragged.dragged, on: part, before: before) {
        choice = KeyRowEditing.apply(change, to: choice)
      }
    }
    try drop(.command, .middle, .escape)
    #expect(choice.row.middle == [.command, .escape, .control])
    try drop(.command, .middle, .control)
    #expect(choice.row.middle == [.escape, .control, .command])
    try drop(.command, .middle, .escape)
    #expect(choice.row.middle == [.command, .escape, .control])
    try drop(.home, .middle, .escape)
    #expect(choice.row.middle == [.command, .home, .escape, .control])
    #expect(choice.row.more.isEmpty)
    try drop(.space, .left, .tab)
    #expect(choice.row.left == [.space, .tab])
    try drop(.control, .left, nil)
    #expect(choice.row.left == [.space, .tab])
    #expect(choice.row.middle == [.command, .home, .escape, .control])
  }
}
