import Testing

@testable import EchoUI

struct HomeRowActionEventTests {
  @Test("a tap on a row that opens sends Open, under any word")
  func opens() {
    for action in [HomeRowAction.open("Open"), .open("Switch")] {
      #expect(action.event(for: "studio") == .open(id: "studio"))
    }
  }

  @Test("a tap on a row that can't open, or is being opened, chooses it and opens nothing")
  func chooses() {
    for action in [HomeRowAction.page, .busy] {
      #expect(action.event(for: "studio") == .select(.mac("studio")))
    }
  }
}
