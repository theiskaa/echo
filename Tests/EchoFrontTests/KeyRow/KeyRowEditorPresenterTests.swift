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
    #expect(editor.parts[0].rows.map(\.key) == [.palette, .talk])
    #expect(editor.parts[1].rows.map(\.key) == KeyRowCatalog.standard.middle)
    #expect(editor.parts.map(\.title) == ["Left", "Middle", "Favorites"])
    #expect(editor.parts.map(\.footnote) == ["Always there", "Scrolls", "Behind More"])
    #expect(editor.parts[2].rows.map(\.key) == KeyRowCatalog.standard.more)
    #expect(editor.dragHint == "Drag a key to move it, or out to remove it. Tap for more.")
  }

  @Test("Actions moves from the left card as any key but is never taken off it, and in another part it can be")
  func actions() throws {
    let left = try #require(state().parts[0].rows.first)
    #expect(left.spoken == "Actions, Left, 1 of 1")
    #expect(!left.removable)
    #expect(left.places.map(\.title) == ["Move to Middle", "Move to Favorites"])
    let moved = state(KeyRowEditing.apply(.move(.palette, to: .middle, before: nil), to: KeyRowChoice()))
    #expect(moved.parts[0].rows.map(\.key) == [.talk])
    #expect(moved.parts[1].rows.last?.key == .palette)
    #expect(moved.parts[1].rows.last?.removable == true)
  }

  @Test("a key reads its name, its part and its place there, and can be removed")
  func rows() throws {
    let parts = state().parts
    let middle = try #require(parts.first { $0.part == .middle })
    let shift = try #require(middle.rows.first { $0.key == .shift })
    let place = try #require(middle.rows.firstIndex { $0.key == .shift }) + 1
    #expect(shift.spoken == "Shift, Middle, \(place) of \(middle.rows.count)")
    #expect(shift.removable)
  }

  @Test("a key offers to move up its part but where it is first, and down it but where it is last")
  func moves() {
    let row = KeyRowArrangement(left: [.palette], middle: [.escape, .tab, .shift], more: [], arrows: true)
    let parts = state(KeyRowChoice(arrangement: row)).parts
    #expect(parts[0].rows.map(\.movesUp) == [false, false])
    #expect(parts[0].rows.map(\.movesDown) == [false, false])
    #expect(parts[1].rows.map(\.movesUp) == [false, true, true])
    #expect(parts[1].rows.map(\.movesDown) == [true, true, false])
  }

  @Test("while the left card holds two keys Move to Left is off, but for Actions, and it shows no empty place")
  func leftFull() throws {
    let row = KeyRowArrangement(left: [.escape, .command], middle: [.shift, .palette], more: [], arrows: true)
    let full = state(KeyRowChoice(arrangement: row))
    let shift = try #require(full.parts[1].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.title) == ["Move to Left", "Move to Favorites"])
    #expect(shift.places.map(\.isEnabled) == [false, true])
    let actions = try #require(full.parts[1].rows.first { $0.key == .palette })
    #expect(actions.places.map(\.isEnabled) == [true, true])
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
    let row = KeyRowArrangement(
      left: [.palette, .tab],
      middle: [.escape, .control, .command],
      more: [.home],
      arrows: true
    )
    var choice = KeyRowChoice(arrangement: row)
    let drop = { (key: KeyRowKey, part: KeyRowPart, over: KeyRowKey?) in
      let editor = state(choice)
      let rows = editor.parts.flatMap(\.rows) + editor.groups.flatMap(\.rows)
      let dragged = try #require(rows.first { $0.key == key })
      if let change = editor.dropped(dragged.dragged, on: part, over: over) {
        choice = KeyRowEditing.apply(change, to: choice)
      }
    }
    try drop(.command, .middle, .escape)
    #expect(choice.row.middle == [.command, .escape, .control])
    try drop(.command, .middle, .control)
    #expect(choice.row.middle == [.escape, .control, .command])
    try drop(.command, .middle, .escape)
    try drop(.home, .middle, .escape)
    #expect(choice.row.middle == [.command, .home, .escape, .control])
    #expect(choice.row.more.isEmpty)
    try drop(.space, .left, .palette)
    #expect(choice.row.left == [.space, .palette, .tab])
    try drop(.control, .left, nil)
    #expect(choice.row.left == [.space, .palette, .tab])
    #expect(choice.row.middle == [.command, .home, .escape, .control])
  }

  @Test("full screen's page is its left and right, where the tools stand, with no middle, favorites or right card")
  func sides() {
    for (tools, parts) in [(StageStand.Side.trailing, [KeyRowPart.middle, .left]), (.leading, [.left, .middle])] {
      let editor = KeyRowEditorPresenter.sides(KeyRowChoice(), tools: tools)
      #expect(editor.sideBySide && editor.right.isEmpty && editor.commands.isEmpty)
      #expect(editor.parts.map(\.title) == ["Left", "Right"])
      #expect(editor.parts.map(\.part) == parts)
      let stays = editor.parts.map { $0.stays.map(\.key) }
      #expect(stays == parts.map { $0 == .left ? [.more, .arrows, .keyboard] : [] })
    }
  }

  @Test("a key at one side of full screen offers the other alone, and one only among the favorites is there to add")
  func sidesMoves() throws {
    let editor = KeyRowEditorPresenter.sides(KeyRowChoice(), tools: .trailing)
    let shift = try #require(editor.parts[0].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.title) == ["Move to Right"])
    let free = editor.groups.flatMap(\.rows)
    #expect(free.contains { $0.key == .spotlight })
  }
}
