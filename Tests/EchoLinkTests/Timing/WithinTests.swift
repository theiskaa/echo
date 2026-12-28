import EchoTestClock
import EchoTestSupport
import Testing

@testable import EchoLink

struct WithinTests {
  @Test("work is waited for only as long as it is given, and none begins once its time is up")
  func limited() async {
    let asked = Recorder<Duration>()
    let late: UInt8? = await within(.milliseconds(300), pause: asked.record) {
      try await ManualClock.never(.seconds(1))
      return 1
    }
    #expect(late == nil)
    #expect(asked.all == [.milliseconds(300)])
    let spent: UInt8? = await within(.zero, pause: asked.record) { 1 }
    #expect(spent == nil)
    #expect(asked.all == [.milliseconds(300)])
    let came: UInt8? = await within(.seconds(1), pause: ManualClock.never) { 7 }
    #expect(came == 7)
  }
}
