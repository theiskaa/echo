import Testing

@testable import EchoMobile

struct ResponderActionsTests {
  @Test("while controlling the system's actions but the paste stop at the stage, and none while watching")
  func systemActionsStop() {
    for action in ["copy:", "cut:", "selectAll:", "undo:", "redo:", "find:", "toggleBoldface:"] {
      #expect(ResponderActions.stops(action: action, controlling: true))
      #expect(!ResponderActions.stops(action: action, controlling: false))
    }
    #expect(!ResponderActions.stops(action: "paste:", controlling: true))
  }

  @Test("while controlling the window's Close stops at the stage, so ⌘W closes the Mac's tab, not Echo's window")
  func closeStops() {
    #expect(ResponderActions.stops(action: "performClose:", controlling: true))
    #expect(!ResponderActions.stops(action: "performClose:", controlling: false))
  }

  @Test("an action of Echo's own menu items, not the system's, is found as ever while controlling")
  func ownActionsFound() {
    #expect(!ResponderActions.stops(action: "performCommand:", controlling: true))
  }
}
