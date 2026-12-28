import EchoLink
import EchoModel
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct MacEditorPresenterTests {
  @Test("with nothing chosen the icon the name suggests is selected, there is nothing to reset, and the field is empty")
  func nothingChosen() {
    let edit = MacEdit(.thisDevice, place: .onRow, own: "Kaan’s Mac Studio", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .thisMac, here: .mac)
    #expect(state.name.isEmpty)
    #expect(state.placeholder == "Kaan’s Mac Studio")
    let selected = state.choices.filter(\.isSelected)
    #expect(selected.map(\.icon) == [.macStudio])
    #expect(!state.canReset)
    #expect(state.note == "Your other devices see this name.")
  }

  @Test("a Mac with phone in its name has a Mac's icon selected, as every icon offered is one")
  func namedLikeAPhone() {
    let edit = MacEdit(.other(id: "a"), place: .onRow, own: "WorkPhone", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .mac)
    let selected = state.choices.filter(\.isSelected)
    #expect(selected.map(\.icon) == [.laptop])
  }

  @Test("another Mac's name is only this Mac's, and anything chosen can be reset")
  func otherMac() {
    let edit = MacEdit(.other(id: "a"), place: .onRow, own: "Office", look: MacLook(icon: .display))
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .mac)
    #expect(state.note == "Only this Mac uses this name.")
    #expect(state.canReset)
  }

  @Test("another Mac's editor stands at its row as the window lists it now, and is gone once the Mac isn't listed")
  func atItsRow() {
    let mac = ListedMac.sharing("Studio", at: "studio.local", key: KeyHash(bytes: Data("Studio".utf8)))
    let edit = MacEdit(.other(id: mac.choiceID), place: .onRow, own: "Studio", look: MacLook())
    let state = MacEditorPresenter.state(edit, in: [mac], here: .iPad)
    #expect(state?.shows(.mac("studio.local"), at: .onRow) == true)
    #expect(MacEditorPresenter.state(edit, in: [], here: .iPad) == nil)
  }

  @Test("this Mac's editor stands at this Mac whatever is listed")
  func thisMacsEditor() {
    let edit = MacEdit(.thisDevice, place: .onRow, own: "Kaan’s Mac Studio", look: MacLook())
    #expect(MacEditorPresenter.state(edit, in: [], here: .mac)?.target == .thisMac)
  }

  @Test("on an iPad a Mac's name is only this iPad's")
  func onAnIPad() {
    let edit = MacEdit(.other(id: "a"), place: .onPage, own: "Office", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .iPad)
    #expect(state.note == "Only this iPad uses this name.")
  }

  @Test("the editor offers only Macs")
  func onlyMacs() {
    let edit = MacEdit(.other(id: "a"), place: .onRow, own: "Maya’s iPad", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .mac)
    #expect(state.choices.map(\.icon) == MacIcon.macs)
    #expect(!state.choices.contains { $0.icon == .iPad })
  }

  @Test("an iPhone's or an iPad's own name has no editor, as Settings changes it where it stands, and this Mac's has")
  func thisDevice() {
    let edit = MacEdit(.thisDevice, place: .onRow, own: "iPhone", look: MacLook(name: "Maya’s iPhone"))
    #expect(MacEditorPresenter.state(edit, in: [], here: .iPhone) == nil)
    #expect(MacEditorPresenter.state(edit, in: [], here: .iPad) == nil)
    #expect(MacEditorPresenter.state(edit, in: [], here: .mac)?.target == .thisMac)
  }
}
