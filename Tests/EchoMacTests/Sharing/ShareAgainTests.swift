import EchoHost
import Testing

@testable import EchoMac

@MainActor
struct ShareAgainTests {
  @Test("sharing that couldn't listen is tried again once a Stop before it ran out, then every five minutes")
  func waits() {
    #expect(ShareAgain.wait(after: 0) == HostService.stopHolds)
    #expect(ShareAgain.wait(after: 1) == .seconds(300))
    #expect(ShareAgain.wait(after: 50) == .seconds(300))
  }
}
