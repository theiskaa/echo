import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct MenuWordsTests {
  @Test("the panel's empty list quotes Share this Mac")
  func share() {
    let line = "On the device you want to see, open Echo and turn on \("Share this Mac".unbroken)."
    #expect(MenuWords.noMacsDetail == line)
  }
}
