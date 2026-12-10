import EchoUI
import Testing

@testable import EchoFront

@MainActor
struct MacEditTests {
  private let other = MacEdit.Mac.other(id: "key AAAA")

  @Test("the draft keeps the name as typed, cut to fit, and Reset leaves nothing chosen")
  func draft() {
    var edit = MacEdit(other, place: .onRow, own: "isswork", look: MacLook(icon: .macMini))
    edit.change(.name(String(repeating: "a", count: 50)))
    #expect(edit.name.count == MacName.longest)
    edit.change(.icon(.iMac))
    #expect(edit.look.icon == .iMac)
    edit.change(.reset)
    #expect(edit.look == MacLook())
  }

  @Test("everything shows the draft over the looks kept, by the Mac's key")
  func shown() {
    var edit = MacEdit(other, place: .onPage, own: "isswork", look: MacLook())
    edit.change(.name("Desk"))
    let shown = edit.shown(over: MacLooks())
    #expect(shown.look("key AAAA").name == "Desk")
  }

  @Test("Save ends the draft and gives it back to be kept, and Cancel ends it with nothing to keep")
  func saveAndCancel() {
    var editing: MacEdit? = MacEdit(other, place: .onPage, own: "isswork", look: MacLook())
    #expect(MacEdit.answer(.name("Desk"), to: &editing) == nil)
    let kept = MacEdit.answer(.save, to: &editing)
    #expect(kept?.look == MacLook(name: "Desk"))
    #expect(editing == nil)
    editing = MacEdit(other, place: .onPage, own: "isswork", look: MacLook())
    #expect(MacEdit.answer(.cancel, to: &editing) == nil)
    #expect(editing == nil)
  }
}
