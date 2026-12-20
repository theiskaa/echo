import Network
import Testing

@testable import EchoLink

struct LinkInterfaceTests {
  @Test("Wi-Fi, cellular and wired each read as themselves, and a tunnel or a loopback as other, never as Wi-Fi")
  func kinds() {
    #expect(LinkInterface(.wifi) == .wifi)
    #expect(LinkInterface(.cellular) == .cellular)
    #expect(LinkInterface(.wiredEthernet) == .wired)
    #expect(LinkInterface(.other) == .other)
    #expect(LinkInterface(.loopback) == .other)
  }
}
