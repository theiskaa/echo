import Testing

@testable import EchoApp

@MainActor
struct SetupWordsTests {
  @Test("Setup with no Mac sharing on this network quotes Share this Mac")
  func noneYet() {
    #expect(SetupWords.noneYet == "None yet. On the other Mac, open Echo and turn on Share this Mac.")
  }
}
