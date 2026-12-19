import Testing

@testable import EchoHost

struct SpacingTallyTests {
  private static let millisecond: UInt64 = 1_000_000
  // A cap of 30 over a capture every sixtieth of a second.
  private static let gap: UInt64 = 1_000_000_000 / 30
  private static let slack: UInt64 = 1_000_000_000 / 60 / 2

  @Test("a second of capped pictures gives one line: its gaps, their median and p95, and how many were too long")
  func line() {
    var tally = SpacingTally()
    // Thirty pictures a gap apart, then one a capture interval late.
    var capturedAt: UInt64 = 0
    for _ in 0..<30 {
      tally.sent(capturedAt: capturedAt, key: false, at: capturedAt, gap: Self.gap, slack: Self.slack)
      capturedAt += Self.gap
    }
    #expect(tally.line(at: 900 * Self.millisecond) == nil)
    capturedAt += 2 * Self.slack
    tally.sent(capturedAt: capturedAt, key: false, at: capturedAt, gap: Self.gap, slack: Self.slack)
    let line = tally.line(at: capturedAt + 100 * Self.millisecond)
    #expect(line == "30 gaps, median 33 ms, p95 33 ms, 1 too long, 0 short")
    #expect(tally.line(at: capturedAt + 5_000 * Self.millisecond) == nil)
  }

  @Test("the last picture of a burst, captured a capture interval after the one before, is short and not too long")
  func burstEnd() {
    var tally = SpacingTally()
    var capturedAt: UInt64 = 0
    for _ in 0..<4 {
      tally.sent(capturedAt: capturedAt, key: false, at: capturedAt, gap: Self.gap, slack: Self.slack)
      capturedAt += Self.gap
    }
    // Captured a capture interval after the last, it goes a gap after it, by the wake.
    let burstEnd = capturedAt - Self.gap + 2 * Self.slack
    tally.sent(capturedAt: burstEnd, key: false, at: capturedAt, gap: Self.gap, slack: Self.slack)
    let line = tally.line(at: capturedAt + 1_000 * Self.millisecond)
    #expect(line == "4 gaps, median 33 ms, p95 33 ms, 0 too long, 1 short")
  }

  @Test("each gap is judged by the cap its picture went under, across a change from 30 to 15")
  func capChanged() {
    var tally = SpacingTally()
    let fifteen = 2 * Self.gap
    tally.sent(capturedAt: 0, key: false, at: 0, gap: Self.gap, slack: Self.slack)
    tally.sent(capturedAt: Self.gap, key: false, at: Self.gap, gap: Self.gap, slack: Self.slack)
    tally.sent(capturedAt: Self.gap + fifteen, key: false, at: Self.gap + fifteen, gap: fifteen, slack: Self.slack)
    tally.sent(
      capturedAt: Self.gap + 2 * fifteen,
      key: false,
      at: Self.gap + 2 * fifteen,
      gap: fifteen,
      slack: Self.slack
    )
    let line = tally.line(at: Self.gap + 1_000 * Self.millisecond)
    #expect(line == "3 gaps, median 67 ms, p95 67 ms, 0 too long, 0 short")
  }

  @Test("a rest between two changes and the gap before a key frame are not gaps of motion")
  func leftOut() {
    var tally = SpacingTally()
    tally.sent(capturedAt: 0, key: false, at: 0, gap: Self.gap, slack: Self.slack)
    tally.sent(capturedAt: Self.gap, key: false, at: Self.gap, gap: Self.gap, slack: Self.slack)
    // Still for two seconds, then a key frame the viewer asked for a moment after the next picture.
    let later = 2_000 * Self.millisecond
    tally.sent(capturedAt: later, key: false, at: later, gap: Self.gap, slack: Self.slack)
    let keyAt = later + Self.millisecond
    tally.sent(capturedAt: keyAt, key: true, at: keyAt, gap: Self.gap, slack: Self.slack)
    let line = tally.line(at: later + 2 * Self.millisecond)
    #expect(line == "1 gaps, median 33 ms, p95 33 ms, 0 too long, 0 short")
  }
}
