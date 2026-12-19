import Testing

@testable import EchoApp

@MainActor
struct MainWordsTests {
  @Test("the page with no Macs quotes Share this Mac")
  func noMacs() {
    #expect(MainWords.noMacsLine == "To pair another Mac, turn on Share this Mac on it.")
  }
}
