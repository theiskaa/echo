import EchoUI
import Testing

@testable import EchoMac

@MainActor
struct MenuWordsTests {
  @Test("the panel's empty list says to turn on sharing, whatever the other device is")
  func share() {
    let line = "On the device you want to see, open Echo and turn on sharing."
    #expect(MenuWords.noMacsDetail == line)
  }
}
