import EchoUI
import Testing

@testable import EchoFront

@MainActor
struct MacEditorPresenterTests {
  @Test("with nothing chosen the icon the name suggests is selected, there is nothing to reset, and the field is empty")
  func nothingChosen() {
    let edit = MacEdit(.thisMac, place: .onRow, own: "Kaan's Mac Studio", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .thisMac, here: .mac)
    #expect(state.name.isEmpty)
    #expect(state.placeholder == "Kaan's Mac Studio")
    let selected = state.choices.filter(\.isSelected)
    #expect(selected.map(\.icon) == [.macStudio])
    #expect(!state.canReset)
    #expect(state.note == MacEditorWords.othersSee)
  }

  @Test("another Mac's name is only this Mac's, and anything chosen can be reset")
  func otherMac() {
    let edit = MacEdit(.other(id: "a"), place: .onRow, own: "isswork", look: MacLook(icon: .display))
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .mac)
    #expect(state.note == "Only this Mac uses this name.")
    #expect(state.canReset)
  }

  @Test("on an iPad a Mac's name is only this iPad's")
  func onAnIPad() {
    let edit = MacEdit(.other(id: "a"), place: .onPage, own: "isswork", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .iPad)
    #expect(state.note == "Only this iPad uses this name.")
  }

  @Test("the editor offers only Macs")
  func onlyMacs() {
    let edit = MacEdit(.other(id: "a"), place: .onRow, own: "Maya's iPad", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .mac)
    #expect(state.choices.map(\.icon) == MacIcon.macs)
    #expect(!state.choices.contains { $0.icon == .iPad })
  }
}
