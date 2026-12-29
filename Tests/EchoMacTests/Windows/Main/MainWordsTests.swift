import Testing

@testable import EchoMac

@MainActor
struct MainWordsTests {
  @Test("the pair page says to turn on sharing, whatever the other device is")
  func addMac() {
    let line = "On the device you want to see, open Echo and turn on sharing. Then click Look Again."
    #expect(MainWords.addMacLine == line)
  }
}
