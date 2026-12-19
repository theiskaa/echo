import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoViewer

struct SessionLoopsTests {
  @Test("the session's waits a test looks for on its clock are the very ones the session keeps")
  func sameWaits() {
    let kept = [ViewerSession.probeInterval, ViewerSession.statsInterval, ViewerSession.silenceCheck]
    #expect(ManualClock.sessionLoops == kept)
    #expect(ManualClock.sessionLoops.count == ManualClock.sessionWaits)
  }
}
