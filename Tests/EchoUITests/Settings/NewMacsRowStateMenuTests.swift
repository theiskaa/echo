import Testing

@testable import EchoUI

struct NewMacsRowStateMenuTests {
  private static func row(control: Bool) -> NewMacsRowState {
    NewMacsRowState(
      title: "New devices can",
      detail: "Each new one still asks you first.",
      symbol: "checkmark.shield",
      watchAndControl: "Watch and control",
      onlyWatch: "Only watch",
      control: control
    )
  }

  @Test("the menu lists watch and control first, keeps the row's words, and shows what a new Mac may do")
  func menu() {
    let controls = Self.row(control: true).menu
    #expect(controls.choices == ["Watch and control", "Only watch"])
    #expect(controls.chosenTitle == "Watch and control")
    #expect(controls.title == "New devices can")
    #expect(controls.detail == "Each new one still asks you first.")
    #expect(controls.symbol == "checkmark.shield")
    #expect(Self.row(control: false).menu.chosenTitle == "Only watch")
  }

  @Test("choosing in the menu lets a new Mac control only for watch and control")
  func choosing() {
    let row = Self.row(control: false)
    #expect(row.control(at: 0))
    #expect(!row.control(at: 1))
  }
}
