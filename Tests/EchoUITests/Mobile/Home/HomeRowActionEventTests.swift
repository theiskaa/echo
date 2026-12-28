import Testing

@testable import EchoUI

struct HomeRowActionEventTests {
  @Test("a tap that opens or tries again sends Open, and so does one that pairs")
  func opens() {
    for action in [HomeRowAction.open, .switchTo("Switch"), .pair("Pair", opens: true)] {
      #expect(action.event(for: "studio") == .open(id: "studio"))
    }
  }

  @Test("a tap that shows the page, or the visit being opened, chooses the Mac and opens nothing")
  func chooses() {
    for action in [HomeRowAction.page, .busy, .pair("Pair", opens: false)] {
      #expect(action.event(for: "studio") == .select(.mac("studio")))
    }
  }

  @Test("only a paired Mac's row has the info button")
  func info() {
    #expect(HomeRowAction.open.hasInfo)
    #expect(HomeRowAction.switchTo("Switch").hasInfo)
    #expect(HomeRowAction.page.hasInfo)
    #expect(!HomeRowAction.busy.hasInfo)
    #expect(!HomeRowAction.pair("Pair", opens: true).hasInfo)
  }
}
