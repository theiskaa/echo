import Testing

@testable import EchoUI

struct PlatformTests {
  @Test("on a Mac a token takes the Mac's value")
  func macValue() {
    #expect(Platform.pick(mac: "the Mac's", mobile: "iOS's") == "the Mac's")
  }
}
