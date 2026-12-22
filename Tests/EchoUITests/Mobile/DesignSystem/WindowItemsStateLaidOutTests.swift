import Testing

@testable import EchoUI

struct WindowItemsStateLaidOutTests {
  // The items with Actions in the menu, as with no keys row that holds it.
  private let items = WindowItemsState(keysMenu: "Keys", keys: "Show Keys", customize: "Customize", palette: "Actions")

  // Where the keys and Take Control stand while watching with the row away, as with a hardware keyboard or Never.
  private func slot(underBar: Bool, deck: Bool) -> KeySlot {
    KeySlotRule.slot(keys: false, watching: true, underBar: underBar, keyboardUp: false, deck: deck)
  }

  @Test("while watching with no keys row to come, Actions is in the menu only where none stands beside Take Control")
  func watching() {
    #expect(items.laidOut(slot(underBar: true, deck: false), rail: nil).menuPalette == nil)
    #expect(items.laidOut(slot(underBar: false, deck: false), rail: nil).menuPalette == nil)
    #expect(items.laidOut(slot(underBar: true, deck: true), rail: nil).menuPalette == "Actions")
  }

  @Test("on the rail More puts All Keys in the place of Actions, which is in the menu meanwhile")
  func swappedOnTheRail() {
    var held = items
    held.paletteInMenu = false
    var keys = PreviewStates.keyRow
    let rail = KeySlotRule.slot(keys: true, watching: false, underBar: false, keyboardUp: false, deck: false)
    #expect(held.laidOut(rail, rail: keys).menuPalette == nil)
    keys.swapped = true
    #expect(held.laidOut(rail, rail: keys).menuPalette == "Actions")
    #expect(held.laidOut(rail, rail: nil).menuPalette == nil)
  }
}
