import Testing

@testable import EchoViewer

struct SoundStandingTests {
  @Test("only an ask starting, waiting on the person at the Mac or playing is active")
  func active() {
    let table: [(SoundStanding, Bool)] = [
      (.off, false),
      (.starting, true),
      (.asking, true),
      (.on, true),
      (.unavailable, false),
      (.denied, false),
      (.lost, false),
    ]
    for (standing, active) in table {
      #expect(standing.isActive == active, "\(standing)")
    }
  }
}
