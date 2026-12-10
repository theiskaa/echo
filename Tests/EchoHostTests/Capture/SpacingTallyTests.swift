import Testing

@testable import EchoHost

struct SpacingTallyTests {
  private static let millisecond: UInt64 = 1_000_000
  // A cap of 30 over a capture every sixtieth of a second.
  private static let gap: UInt64 = 1_000_000_000 / 30
  private static let slack: UInt64 = 1_000_000_000 / 60 / 2

  @Test("a second of capped pictures gives one line: its gaps, their median and p95, and how many fell outside the cap")
  func line() {
    var tally = SpacingTally()
    // Thirty pictures a gap apart, then one a capture interval late.
    var capturedAt: UInt64 = 0
    for _ in 0..<30 {
      tally.sent(capturedAt: capturedAt, key: false, at: capturedAt)
      capturedAt += Self.gap
    }
    #expect(tally.line(at: 900 * Self.millisecond, gap: Self.gap, slack: Self.slack) == nil)
    capturedAt += 2 * Self.slack
    tally.sent(capturedAt: capturedAt, key: false, at: capturedAt)
    let line = tally.line(at: capturedAt + 100 * Self.millisecond, gap: Self.gap, slack: Self.slack)
    #expect(line == "30 gaps, median 33 ms, p95 33 ms, 1 outside 25 to 42 ms")
    #expect(tally.line(at: capturedAt + 5_000 * Self.millisecond, gap: Self.gap, slack: Self.slack) == nil)
  }

  @Test("a rest between two changes and the gap before a key frame are not gaps of motion")
  func leftOut() {
    var tally = SpacingTally()
    tally.sent(capturedAt: 0, key: false, at: 0)
    tally.sent(capturedAt: Self.gap, key: false, at: Self.gap)
    // Still for two seconds, then a key frame the viewer asked for a moment after the next picture.
    let later = 2_000 * Self.millisecond
    tally.sent(capturedAt: later, key: false, at: later)
    tally.sent(capturedAt: later + Self.millisecond, key: true, at: later + Self.millisecond)
    let line = tally.line(at: later + 2 * Self.millisecond, gap: Self.gap, slack: Self.slack)
    #expect(line == "1 gaps, median 33 ms, p95 33 ms, 0 outside 25 to 42 ms")
  }
}
