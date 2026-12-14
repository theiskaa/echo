import Testing

@testable import EchoUI

struct KeySlotRuleTests {
  @Test("under the bar a Mac the person may control keeps the keys row's place alike watching and controlling")
  func equalAcrossModes() {
    // Watching, the row is away and the watching bar stands in its place; controlling, the row shows or not.
    let watching = KeySlotRule.stands(row: false, controllable: true, underBar: true, deck: false)
    let controllingWithRow = KeySlotRule.stands(row: true, controllable: true, underBar: true, deck: false)
    let controllingWithout = KeySlotRule.stands(row: false, controllable: true, underBar: true, deck: false)
    #expect(watching)
    #expect(watching == controllingWithRow)
    #expect(watching == controllingWithout)
  }

  @Test("the row going for a hardware keyboard or with Never keeps its place while the person controls")
  func rowAway() {
    #expect(KeySlotRule.stands(row: false, controllable: true, underBar: true, deck: false))
  }

  @Test("over a trackpad the place is the row's alone, which shows alike watching and controlling there")
  func deck() {
    for row in [false, true] {
      #expect(KeySlotRule.stands(row: row, controllable: true, underBar: true, deck: true) == row)
    }
  }

  @Test("beside the rail the place is the row's alone, which comes with Echo's keyboard")
  func besideRail() {
    for row in [false, true] {
      #expect(KeySlotRule.stands(row: row, controllable: true, underBar: false, deck: false) == row)
    }
  }

  @Test("a Mac that lets this device only watch has no place for keys")
  func watchOnly() {
    #expect(!KeySlotRule.stands(row: false, controllable: false, underBar: true, deck: false))
  }
}
