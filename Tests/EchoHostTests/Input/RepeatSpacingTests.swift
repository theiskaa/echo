import EchoWire
import Testing

@testable import EchoHost

struct RepeatSpacingTests {
  private let pace = KeyRepeatPace(delayMicroseconds: 225_000, intervalMicroseconds: 30_000)

  @Test("repeats a little early for the link's jitter go, a burst behind them is held back, and none go while off")
  func jitterBurstAndOff() {
    var spacing = RepeatSpacing(pace: pace)
    spacing.down(51, at: .zero)
    let times: [Duration] = [.milliseconds(30), .milliseconds(50), .milliseconds(51), .milliseconds(52)]
    let went = times.map { spacing.allows(51, at: $0) }
    #expect(went == [true, true, false, false])
    spacing.pace = .off
    let whileOff = spacing.allows(51, at: .seconds(1))
    #expect(!whileOff)
  }
}
