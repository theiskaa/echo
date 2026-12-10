import Testing

@testable import EchoMobile

struct KeyRepeatPaceTests {
  @Test("macOS's own pace is a step of each slider")
  func standardSteps() {
    let delay = KeyRepeatPace.step(of: KeyRepeatPace.standard.delay, in: KeyRepeatPace.delays)
    let interval = KeyRepeatPace.step(of: KeyRepeatPace.standard.interval, in: KeyRepeatPace.intervals)
    #expect(KeyRepeatPace.delays[delay] == KeyRepeatPace.standard.delay)
    #expect(KeyRepeatPace.intervals[interval] == KeyRepeatPace.standard.interval)
  }

  @Test("a pace between steps is read as the nearest step")
  func nearest() {
    #expect(KeyRepeatPace.step(of: .milliseconds(480), in: KeyRepeatPace.delays) == 4)
    #expect(KeyRepeatPace.step(of: .seconds(9), in: KeyRepeatPace.delays) == 0)
  }

  @Test("the delays go from long to short, and the intervals from slow to fast")
  func order() {
    #expect(KeyRepeatPace.delays == KeyRepeatPace.delays.sorted(by: >))
    #expect(KeyRepeatPace.intervals == KeyRepeatPace.intervals.sorted(by: >))
  }
}
