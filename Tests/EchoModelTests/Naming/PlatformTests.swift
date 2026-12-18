import Testing

@testable import EchoModel

struct PlatformTests {
  @Test("a token takes the Mac's value on a Mac, and the other on an iPad or a phone")
  func platformValue() {
    #if os(macOS)
      #expect(Platform.pick(mac: "the Mac's", mobile: "iOS's") == "the Mac's")
    #else
      #expect(Platform.pick(mac: "the Mac's", mobile: "iOS's") == "iOS's")
    #endif
  }
}
