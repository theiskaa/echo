import Testing

@testable import EchoMobile

struct KeyRepeatPaceTests {
  @Test("macOS's own pace is a step of each stepper")
  func standardSteps() {
    let delay = EchoMobile.KeyRepeatPace.step(
      of: EchoMobile.KeyRepeatPace.standard.delay,
      in: EchoMobile.KeyRepeatPace.delays
    )
    let interval = EchoMobile.KeyRepeatPace.step(
      of: EchoMobile.KeyRepeatPace.standard.interval,
      in: EchoMobile.KeyRepeatPace.intervals
    )
    #expect(EchoMobile.KeyRepeatPace.delays[delay] == EchoMobile.KeyRepeatPace.standard.delay)
    #expect(EchoMobile.KeyRepeatPace.intervals[interval] == EchoMobile.KeyRepeatPace.standard.interval)
  }

  @Test("a pace between steps is read as the nearest step")
  func nearest() {
    let near = EchoMobile.KeyRepeatPace.step(of: .milliseconds(480), in: EchoMobile.KeyRepeatPace.delays)
    #expect(EchoMobile.KeyRepeatPace.delays[near] == .milliseconds(500))
    #expect(
      EchoMobile.KeyRepeatPace.step(of: .seconds(9), in: EchoMobile.KeyRepeatPace.delays) == EchoMobile.KeyRepeatPace
        .delays.count - 1
    )
  }

  @Test("a step up is a longer delay, and more repeats a second")
  func order() {
    #expect(EchoMobile.KeyRepeatPace.delays == EchoMobile.KeyRepeatPace.delays.sorted(by: <))
    #expect(EchoMobile.KeyRepeatPace.rates == EchoMobile.KeyRepeatPace.rates.sorted(by: <))
    #expect(EchoMobile.KeyRepeatPace.intervals == EchoMobile.KeyRepeatPace.intervals.sorted(by: >))
  }
}
