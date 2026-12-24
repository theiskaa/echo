import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct MenuWordsTests {
  @Test("the panel's empty list quotes Share this Mac")
  func share() {
    #expect(MenuWords.noMacsDetail == "On your other Mac, open Echo and turn on \("Share this Mac".unbroken).")
  }
}
