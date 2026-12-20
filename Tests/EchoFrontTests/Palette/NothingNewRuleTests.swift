import Testing

@testable import EchoFront

struct NothingNewRuleTests {
  @Test("nothing new is said only when no copy was heard since the palette opened and no fetch shows")
  func says() {
    #expect(NothingNewRule.says(heard: 0, fetchShows: false))
    #expect(!NothingNewRule.says(heard: 1, fetchShows: false))
    #expect(!NothingNewRule.says(heard: 0, fetchShows: true))
  }
}
