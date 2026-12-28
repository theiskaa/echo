import Testing

@testable import EchoMac

@MainActor
struct MainWordsTests {
  @Test("the pair page quotes Share this Mac, as the other Mac names its switch")
  func addMac() {
    let line = "On the device you want to see, open Echo and turn on Share this Mac. Then click Look Again."
    #expect(MainWords.addMacLine == line)
  }
}
