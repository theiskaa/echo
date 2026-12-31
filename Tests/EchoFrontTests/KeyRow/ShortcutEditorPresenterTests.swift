import EchoModel
import EchoWire
import Testing

@testable import EchoFront

struct ShortcutEditorPresenterTests {
  @Test("a new shortcut has no key and no Save until one is picked, says what to do, and has no Delete")
  func new() {
    let form = ShortcutEditorPresenter.state(ShortcutDraft(new: "a"), choice: KeyRowChoice(), mac: "Studio")
    #expect(form.title == "New Shortcut")
    #expect(form.key.chosen == 0)
    #expect(form.keyFace == "Key")
    #expect(form.modifiers.map(\.glyph) == ["⌃", "⌥", "⇧", "⌘"])
    #expect(form.modifiers.map(\.name) == ["Control", "Option", "Shift", "Command"])
    #expect(form.modifiers.allSatisfy { !$0.isOn && $0.value == "Off" })
    #expect(form.keysFootnote == "Tap the keys that go together, then choose the last one.")
    #expect(form.nameFootnote == "Leave empty to name it after its keys.")
    #expect(!form.canSave)
    #expect(form.delete == nil)
  }

  @Test("modifiers alone are no shortcut yet: the name's line waits for the last key")
  func modifiersAlone() {
    let draft = ShortcutEditorPresenter.answer(.modifier(3, true), to: ShortcutDraft(new: "a"))
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: nil)
    #expect(form.modifiers.map(\.isOn) == [false, false, false, true])
    #expect(form.nameFootnote == "Leave empty to name it after its keys.")
    #expect(!form.canSave)
  }

  @Test("the modifiers come in macOS's order, and with its last key the form says what the shortcut is called")
  func picking() {
    var draft = ShortcutDraft(new: "a")
    draft = ShortcutEditorPresenter.answer(.modifier(3, true), to: draft)
    draft = ShortcutEditorPresenter.answer(.modifier(1, true), to: draft)
    let left = RowShortcutRules.keys.firstIndex(of: .left) ?? 0
    draft = ShortcutEditorPresenter.answer(.key(left + 1), to: draft)
    draft = ShortcutEditorPresenter.answer(.name("Word Left"), to: draft)
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: nil)
    #expect(form.modifiers.map(\.isOn) == [false, true, false, true])
    #expect(form.modifiers.map(\.value) == ["Off", "On", "Off", "On"])
    #expect(form.keysFootnote == "Tap the keys that go together, then choose the last one.")
    #expect(form.name == "Word Left")
    #expect(form.keyFace == "←")
    #expect(form.key.chosenTitle == "Left Arrow")
    #expect(form.nameFootnote == "Left empty, it is called ⌥⌘←.")
    #expect(form.canSave)
    #expect(draft.shortcut == RowShortcut(id: "a", name: "Word Left", modifiers: [.option, .command], key: .left))
  }

  @Test("a shortcut that empties the Trash says so under its keys, naming the Mac")
  func warning() {
    var draft = ShortcutDraft(new: "a")
    draft.modifiers = [.option, .shift, .command]
    draft.key = .delete
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: "Studio")
    #expect(form.keysFootnote == "In Finder, empties the Trash on Studio without asking.")
  }

  @Test("a shortcut that would lock the Mac shows its keys and why, and Save stays off")
  func locks() {
    var draft = ShortcutDraft(new: "a")
    draft.modifiers = [.control, .command]
    draft.key = .character("q")
    let form = ShortcutEditorPresenter.state(draft, choice: KeyRowChoice(), mac: "Studio")
    #expect(form.modifiers.map(\.isOn) == [true, false, false, true])
    #expect(form.keyFace == "Q")
    #expect(
      form.keysFootnote
        == "Locks Studio’s screen, which cuts you off until it’s unlocked, so it can’t be a shortcut."
    )
    #expect(form.nameFootnote == "Leave empty to name it after its keys.")
    #expect(!form.canSave)
    #expect(draft.shortcut == nil)
  }

  @Test("editing a shortcut on the row or at full screen's sides alone, Delete asks first; one in Add goes at once")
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
    let atSides = KeyRowEditing.save(shortcut, in: KeyRowChoice(), at: .sides)
    let there = ShortcutEditorPresenter.state(ShortcutDraft(editing: shortcut), choice: atSides, mac: nil)
    #expect(there.deleteQuestion != nil)
  }

  @Test("a shortcut counts as changed while it isn't as it opened: a new one as it starts, a kept one as it was kept")
  func changed() {
    let start = ShortcutDraft(new: "a")
    let held = ShortcutEditorPresenter.answer(.modifier(3, true), to: start)
    let shortcut = RowShortcut(id: "b", name: "Left", modifiers: .command, key: .left)
    let choice = KeyRowEditing.save(shortcut, in: KeyRowChoice())
    let kept = ShortcutDraft(editing: shortcut)
    let renamed = ShortcutEditorPresenter.answer(.name(""), to: kept)
    let changed = [start, held, kept, renamed].map {
      ShortcutEditorPresenter.state($0, choice: choice, mac: nil)
        .isChanged
    }
    #expect(changed == [false, true, false, true])
  }

  @Test("the menu's first choice takes the key away again")
  func noKey() {
    var draft = ShortcutDraft(new: "a")
    draft.key = .left
    #expect(ShortcutEditorPresenter.answer(.key(0), to: draft).key == nil)
  }
}
