import EchoFront
import EchoUI
import EchoWire
import Testing

@testable import EchoMobile

struct ShortcutEditorPresenterTests {
  @Test("a new shortcut has no key and no Save until one is picked, and no Delete")
  func new() {
    let form = ShortcutEditorPresenter.state(ShortcutDraft(new: "a"), choice: KeyRowChoice(), mac: "Studio")
    #expect(form.title == "New Shortcut")
    #expect(form.key.chosen == 0)
    #expect(!form.canSave)
    #expect(form.shown.isEmpty)
    #expect(form.delete == nil)
  }

  @Test("the modifiers come in macOS's order, and picking a key shows how it will read")
  func picking() {
    var draft = ShortcutDraft(new: "a")
    draft = ShortcutEditorPresenter.answer(.modifier(3, true), to: draft)
    draft = ShortcutEditorPresenter.answer(.modifier(1, true), to: draft)
    let left = RowShortcutRules.keys.firstIndex(of: .left) ?? 0
    draft = ShortcutEditorPresenter.answer(.key(left + 1), to: draft)
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: nil)
    #expect(form.modifiers.map(\.isOn) == [false, true, false, true])
    #expect(form.shown == ["⌥", "⌘", "←"])
    #expect(form.spoken == "Option Command Left Arrow")
    #expect(form.canSave)
    #expect(draft.shortcut == RowShortcut(id: "a", name: "", modifiers: [.option, .command], key: .left))
  }

  @Test("a shortcut that empties the Trash says so, naming the Mac")
  func warning() {
    var draft = ShortcutDraft(new: "a")
    draft.modifiers = [.option, .shift, .command]
    draft.key = .delete
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: "Studio")
    #expect(form.warning == "In Finder, empties the Trash on Studio without asking.")
  }

  @Test("a shortcut that would lock the Mac shows its keys and why, and Save stays off")
  func locks() {
    var draft = ShortcutDraft(new: "a")
    draft.modifiers = [.control, .command]
    draft.key = .character("q")
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: "Studio")
    #expect(form.shown == ["⌃", "⌘", "Q"])
    #expect(form.warning == "Locks Studio's screen, which Echo can't unlock, so it can't be a shortcut.")
    #expect(!form.canSave)
    #expect(draft.shortcut == nil)
  }

  @Test("editing a shortcut on the row, Delete asks first; one in Add Keys goes at once")
  func delete() {
    let shortcut = RowShortcut(id: "a", name: "", modifiers: .command, key: .left)
    let onRow = KeyRowEditing.save(shortcut, in: KeyRowChoice())
    let form = ShortcutEditorPresenter.state(ShortcutDraft(editing: shortcut), choice: onRow, mac: nil)
    #expect(form.title == "Edit Shortcut")
    #expect(form.delete == "Delete Shortcut")
    #expect(form.deleteQuestion?.title == "Delete this shortcut?")
    let off = KeyRowEditing.apply(.remove(.shortcut("a")), to: onRow)
    let away = ShortcutEditorPresenter.state(ShortcutDraft(editing: shortcut), choice: off, mac: nil)
    #expect(away.deleteQuestion == nil)
  }

  @Test("the menu's first choice takes the key away again")
  func noKey() {
    var draft = ShortcutDraft(new: "a")
    draft.key = .left
    #expect(ShortcutEditorPresenter.answer(.key(0), to: draft).key == nil)
  }
}
