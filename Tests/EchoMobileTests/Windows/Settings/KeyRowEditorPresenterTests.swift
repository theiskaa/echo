import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct KeyRowEditorPresenterTests {
  private func state(_ choice: KeyRowChoice = KeyRowChoice()) -> KeyRowEditorState {
    KeyRowEditorPresenter.state(choice, width: 377)
  }

  @Test("the parts list the left card's keys, the middle's and the favorites, in the row's order")
  func parts() {
    let editor = state()
    #expect(editor.parts.map(\.part) == [.left, .middle, .more])
    #expect(editor.parts[0].rows.isEmpty)
    #expect(editor.parts[1].rows.map(\.key) == KeyRowCatalog.standard.middle)
    #expect(editor.parts.map(\.title) == ["Left", "Middle", "Favorites"])
    #expect(editor.parts[2].rows.map(\.key) == KeyRowCatalog.standard.more)
  }

  @Test("a key reads its name and its part, and can be removed")
  func rows() throws {
    let parts = state().parts
    let middle = try #require(parts.first { $0.part == .middle })
    let shift = try #require(middle.rows.first { $0.key == .shift })
    #expect(shift.spoken == "Shift, Middle")
    #expect(shift.removable)
  }

  @Test("Move to Left is off while the left card holds two keys")
  func leftFull() throws {
    let row = KeyRowArrangement(left: [.escape, .command], middle: [.shift], more: [], arrows: true)
    let shift = try #require(state(KeyRowChoice(arrangement: row)).parts[1].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.title) == ["Move to Left", "Move to Favorites"])
    #expect(shift.places.map(\.isEnabled) == [false, true])
  }

  @Test("on the standard row a key can move to the free left end")
  func leftFree() throws {
    let shift = try #require(state().parts[1].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.isEnabled) == [true, true])
  }

  @Test("Add Keys lists the keys in no part, in their groups, and ends with the person's shortcuts")
  func addKeys() throws {
    let shortcut = RowShortcut(id: "a", name: "Word Left", modifiers: .option, key: .left)
    let choice = KeyRowChoice(shortcuts: [shortcut])
    let groups = state(choice).groups
    #expect(groups.map(\.title) == ["Keys", "Moving", "Function Keys", "Commands", "Mac", "Your Shortcuts"])
    #expect(groups[0].rows.map(\.key) == [.space, .returnKey, .delete])
    #expect(groups[0].rows[0].places.map(\.title) == ["Add to Left", "Add to Middle", "Add to Favorites"])
    #expect(
      groups[3].rows.map(\.key)
        == [
          .redo, .cut, .paste, .save, .newTab, .closeWindow, .minimize, .hideApp, .commandB, .screenshotToolbar,
          .quitApp,
        ]
        .map(KeyRowKey.macCommand)
    )
    #expect(groups.last?.rows.map(\.key) == [.shortcut("a")])
    #expect(groups.last?.rows.first?.edit == "Edit Shortcut…")
    #expect(groups.last?.new == "New Shortcut…")
  }

  @Test("the arrows' switch follows the row, and More stays in the right card")
  func right() {
    let hidden = KeyRowEditing.apply(.arrows(false), to: KeyRowChoice())
    #expect(!state(hidden).arrows.isOn)
    #expect(state().arrows.isOn)
    #expect(state().more.key == .more)
  }

  @Test("the preview draws the person's row at rest: every modifier off, every key sending, no panel, list or tip")
  func previewAtRest() throws {
    let trash = RowShortcut(id: "a", name: "Trash", modifiers: [.option, .shift, .command], key: .delete)
    let row = KeyRowArrangement(left: [.tab], middle: [.shortcut("a"), .shift, .command], more: [.home], arrows: true)
    let preview = state(KeyRowChoice(arrangement: row, shortcuts: [trash])).preview
    #expect(preview.isEnabled)
    #expect(preview.left == [.tab])
    #expect(preview.middle == [.shortcut("a"), .shift, .command])
    #expect(preview.right == [.more, .arrows, .keyboard])
    #expect(preview.shortcuts == [.home, .allKeys])
    #expect(!preview.swapped)
    #expect(preview.allKeys == nil)
    #expect(preview.panel == nil)
    #expect(preview.tip == nil)
    let caps = preview.caps([.shift, .command, .shortcut("a")])
    #expect(caps.map(\.latch) == [.off, .off, nil])
    #expect(caps.map(\.value) == ["Off", "Off", "Option Shift Command Delete"])
    #expect(caps.map(\.name) == ["Shift", "Command", "Trash"])
    #expect(caps.allSatisfy { !$0.quiet })
  }
}
