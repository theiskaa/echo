import EchoLink
import EchoModel
import Foundation
import Testing

@testable import EchoFront

@MainActor
struct MacEditorPresenterTests {
  @Test("with nothing chosen the icon the name suggests is selected, there is nothing to reset, and the field is empty")
  func nothingChosen() {
    let edit = MacEdit(.thisDevice, place: .onRow, own: "Kaan's Mac Studio", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .thisMac, here: .mac)
    #expect(state.name.isEmpty)
    #expect(state.placeholder == "Kaan's Mac Studio")
    let selected = state.choices.filter(\.isSelected)
    #expect(selected.map(\.icon) == [.macStudio])
    #expect(!state.canReset)
    #expect(state.note == "Other Macs see this name.")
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
    let mac = ListedMac(
      id: "studio.local",
      name: "Studio",
      address: "studio.local",
      online: true,
      sharing: true,
      otherKey: false,
      pairedKey: KeyHash(bytes: Data("Studio".utf8))
    )
    let edit = MacEdit(.other(id: mac.choiceID), place: .onRow, own: "Studio", look: MacLook())
    let state = MacEditorPresenter.state(edit, in: [mac], here: .iPad)
    #expect(state?.shows(.mac("studio.local"), at: .onRow) == true)
    #expect(MacEditorPresenter.state(edit, in: [], here: .iPad) == nil)
  }

  @Test("this Mac's editor stands at this Mac whatever is listed")
  func thisMacsEditor() {
    let edit = MacEdit(.thisDevice, place: .onRow, own: "Kaan's Mac Studio", look: MacLook())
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
    let edit = MacEdit(.other(id: "a"), place: .onRow, own: "Maya's iPad", look: MacLook())
    let state = MacEditorPresenter.state(edit, target: .mac("a"), here: .mac)
    #expect(state.choices.map(\.icon) == MacIcon.macs)
    #expect(!state.choices.contains { $0.icon == .iPad })
  }

  @Test("an iPhone's own name is changed with its own icon drawn, no icons to pick, and who sees it")
  func thisIPhone() {
    let edit = MacEdit(.thisDevice, place: .onRow, own: "iPhone", look: MacLook(name: "Maya's iPhone"))
    let state = MacEditorPresenter.state(edit, target: .thisMac, here: .iPhone)
    #expect(state.icon == .iPhone)
    #expect(state.choices.isEmpty)
    #expect(state.note == "Your Macs see this name.")
    #expect(state.canReset)
  }

  @Test("an iPad's own name, reset, keeps the iPad's icon and has nothing more to reset")
  func thisIPadReset() {
    var edit = MacEdit(.thisDevice, place: .onRow, own: "iPad", look: MacLook(name: "Desk"))
    edit.change(.reset)
    let state = MacEditorPresenter.state(edit, target: .thisMac, here: .iPad)
    #expect(state.icon == .iPad)
    #expect(state.name.isEmpty)
    #expect(!state.canReset)
  }
}
