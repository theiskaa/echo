import CoreGraphics
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct KeyRowEditorPresenterTests {
  private func state(_ choice: KeyRowChoice = KeyRowChoice(), width: CGFloat? = 377) -> KeyRowEditorState {
    let preview = KeyRowPresenter.state(
      KeyRowPresses.Shown(trayOpen: true),
      row: choice.row,
      shortcuts: choice.shortcuts,
      isEnabled: true,
      tip: KeyRowPresenter.pasteTip,
      nudges: true
    )
    return KeyRowEditorPresenter.state(choice, preview: preview, previewWidth: width)
  }

  @Test("the parts list the left card's keys, the middle's and More's, in the row's order")
  func parts() {
    let editor = state()
    #expect(editor.parts.map(\.part) == [.left, .middle, .more])
    #expect(editor.parts[0].rows.map(\.key) == [.escape, .command])
    #expect(editor.parts[1].rows.map(\.key) == KeyRowCatalog.standard.middle)
    #expect(editor.parts.map(\.title) == ["Left", "Middle", "More"])
  }

  @Test("the preview shows the row still, its tray shut, no tip and no slide, at the width it last laid out")
  func preview() {
    let editor = state()
    #expect(!editor.preview.trayOpen)
    #expect(editor.preview.tip == nil)
    #expect(!editor.preview.nudges)
    #expect(editor.previewWidth == 377)
  }

  @Test("a key reads its name and its part, and Pointing has no Remove")
  func rows() throws {
    let parts = state().parts
    let middle = try #require(parts.first { $0.part == .middle })
    let shift = try #require(middle.rows.first { $0.key == .shift })
    #expect(shift.spoken == "Shift, Middle")
    #expect(shift.removable)
    #expect(try !#require(middle.rows.first { $0.key == .mode }).removable)
  }

  @Test("Move to Left is off while the left card holds two keys")
  func leftFull() throws {
    let shift = try #require(state().parts[1].rows.first { $0.key == .shift })
    #expect(shift.places.map(\.title) == ["Move to Left", "Move to More"])
    #expect(shift.places.map(\.isEnabled) == [false, true])
  }

  @Test("Add Keys lists the keys in no part, in their groups, and ends with the person's shortcuts")
  func addKeys() throws {
    let shortcut = RowShortcut(id: "a", name: "Word Left", modifiers: .option, key: .left)
    let choice = KeyRowChoice(shortcuts: [shortcut])
    let groups = state(choice).groups
    #expect(groups.map(\.title) == ["Keys", "Function Keys", "Mac", "Your Shortcuts"])
    #expect(groups[0].rows.map(\.key) == [.space, .returnKey, .delete])
    #expect(groups[0].rows[0].places.map(\.title) == ["Add to Left", "Add to Middle", "Add to More"])
    #expect(groups.last?.rows.map(\.key) == [.shortcut("a")])
    #expect(groups.last?.rows.first?.edit == "Edit Shortcut…")
    #expect(groups.last?.new == "New Shortcut…")
  }

  @Test("the arrows' switch follows the row, and More stays in the right card")
  func right() {
    let hidden = KeyRowEditing.apply(.arrows(false), to: KeyRowChoice())
    #expect(!state(hidden).arrows.isOn)
    #expect(state().arrows.isOn)
    let right = state().right
    #expect(right.map(\.key) == [.more])
  }
}
