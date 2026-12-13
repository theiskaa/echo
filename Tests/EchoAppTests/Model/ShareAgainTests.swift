import Testing

@testable import EchoApp

@MainActor
struct ShareAgainTests {
  @Test("sharing that couldn't listen is tried again soon, then less often, at least every five minutes")
  func waits() {
    #expect(ShareAgain.wait(after: 0) == .seconds(5))
    #expect(ShareAgain.wait(after: 1) == .seconds(30))
    #expect(ShareAgain.wait(after: 2) == .seconds(300))
    #expect(ShareAgain.wait(after: 50) == .seconds(300))
  }
}
