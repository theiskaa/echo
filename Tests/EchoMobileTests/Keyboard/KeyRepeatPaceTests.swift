import Testing

@testable import EchoMobile

struct KeyRepeatPaceTests {
  @Test("macOS's own pace is a step of each stepper")
  func standardSteps() {
    let delay = KeyRepeatPace.step(of: KeyRepeatPace.standard.delay, in: KeyRepeatPace.delays)
    let interval = KeyRepeatPace.step(of: KeyRepeatPace.standard.interval, in: KeyRepeatPace.intervals)
    #expect(KeyRepeatPace.delays[delay] == KeyRepeatPace.standard.delay)
    #expect(KeyRepeatPace.intervals[interval] == KeyRepeatPace.standard.interval)
  }

  @Test("a pace between steps is read as the nearest step")
  func nearest() {
    let near = KeyRepeatPace.step(of: .milliseconds(480), in: KeyRepeatPace.delays)
    #expect(KeyRepeatPace.delays[near] == .milliseconds(500))
    #expect(KeyRepeatPace.step(of: .seconds(9), in: KeyRepeatPace.delays) == KeyRepeatPace.delays.count - 1)
  }

  @Test("a step up is a longer delay, and more repeats a second")
  func order() {
    #expect(KeyRepeatPace.delays == KeyRepeatPace.delays.sorted(by: <))
    #expect(KeyRepeatPace.rates == KeyRepeatPace.rates.sorted(by: <))
    #expect(KeyRepeatPace.intervals == KeyRepeatPace.intervals.sorted(by: >))
  }
}
