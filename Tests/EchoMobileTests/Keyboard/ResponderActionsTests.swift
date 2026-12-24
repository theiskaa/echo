import Testing

@testable import EchoMobile

struct ResponderActionsTests {
  @Test("while the keys are the Mac's the system's actions but the paste stop at the stage, and none while watching")
  func systemActionsStop() {
    for action in ["copy:", "cut:", "selectAll:", "undo:", "redo:", "find:", "toggleBoldface:"] {
      #expect(ResponderActions.stops(action: action, keysAreTheirs: true))
      #expect(!ResponderActions.stops(action: action, keysAreTheirs: false))
    }
    #expect(!ResponderActions.stops(action: "paste:", keysAreTheirs: true))
  }

  @Test("while controlling the window's Close stops at the stage, so ⌘W closes the Mac's tab, not Echo's window")
  func closeStops() {
    #expect(ResponderActions.stops(action: "performClose:", keysAreTheirs: true))
    #expect(!ResponderActions.stops(action: "performClose:", keysAreTheirs: false))
  }

  @Test("an action of Echo's own menu items, not the system's, is found as ever while controlling")
  func ownActionsFound() {
    #expect(!ResponderActions.stops(action: "performCommand:", keysAreTheirs: true))
  }
}
