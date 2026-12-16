import Testing

@testable import EchoApp

@MainActor
struct PairCodeWordsTests {
  @Test("the pairing sheet, its row and its menu item say Pair iPhone or iPad, and its note quotes Share this Mac")
  func names() {
    #expect(PairCodeWords.title == "Pair iPhone or iPad")
    #expect(PairCodeWords.menu == "Pair iPhone or iPad…")
    #expect(PairCodeWords.sharingOff == "Turn on Share this Mac to pair.")
  }
}
