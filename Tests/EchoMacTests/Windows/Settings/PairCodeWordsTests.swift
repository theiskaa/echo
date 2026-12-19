import Testing

@testable import EchoMac

@MainActor
struct PairCodeWordsTests {
  @Test("the panel's menu item says Pair iPhone or iPad, and the sheet's note quotes Share this Mac")
  func names() {
    #expect(PairCodeWords.menu == "Pair iPhone or iPad…")
    #expect(PairCodeWords.sharingOff == "Turn on Share this Mac to pair.")
  }
}
