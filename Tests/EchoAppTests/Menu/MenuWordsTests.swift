import Testing

@testable import EchoApp

@MainActor
struct MenuWordsTests {
  @Test("the panel's switch says Share this Mac, and its empty list quotes it")
  func share() {
    #expect(MenuWords.share == "Share this Mac")
    #expect(MenuWords.noMacsDetail == "On your other Mac, open Echo and turn on Share this Mac.")
  }

  @Test("the panel says what this Mac can't give as the banner says it")
  func asTheBanner() {
    #expect(MenuWords.needsScreenRecording == "Echo needs Screen Recording to share it.")
    #expect(MenuWords.needsAccessibility == "To let it control this Mac, turn on Accessibility for Echo.")
    #expect(MenuWords.connected(since: "15:39") == "Connected · since 15:39")
    #expect(MenuWords.watchingOnly(since: "15:39") == "Watching only · since 15:39")
  }
}
