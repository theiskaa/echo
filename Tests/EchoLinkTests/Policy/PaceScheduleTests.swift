import EchoTestSupport
import Testing

@testable import EchoLink

struct PaceScheduleTests {
  private let start = ManualClock().now

  private func at(_ milliseconds: Int) -> ManualClock.Instant {
    start.advanced(by: .milliseconds(milliseconds))
  }

  @Test("a piece is due a gap after the one before was due, so time spent sending counts against the gap")
  func dueAfterDue() {
    var schedule = PaceSchedule<ManualClock.Instant>()
    #expect(schedule.sent(at: at(0), gap: .milliseconds(20)) == .milliseconds(20))
    // The second piece left 3 ms late, having taken that long to send: the third is still due at 40 ms.
    #expect(schedule.sent(at: at(23), gap: .milliseconds(20)) == .milliseconds(17))
    #expect(schedule.sent(at: at(40), gap: .milliseconds(20)) == .milliseconds(20))
  }

  @Test("waits under 2 ms are added up rather than slept one by one, as a folder of small files would ask for")
  func shortWaitsAddUp() {
    var schedule = PaceSchedule<ManualClock.Instant>()
    #expect(schedule.sent(at: at(0), gap: .microseconds(800)) == nil)
    #expect(schedule.sent(at: at(0), gap: .microseconds(800)) == nil)
    #expect(schedule.sent(at: at(0), gap: .microseconds(800)) == .microseconds(2400))
  }

  @Test("a sender behind its schedule catches up at most 10 ms of the pace at once, then keeps the pace")
  func catchesUp() {
    var schedule = PaceSchedule<ManualClock.Instant>()
    _ = schedule.sent(at: at(0), gap: .milliseconds(4))
    // Half a second late: the pieces due meanwhile aren't all sent at once, only 10 ms of them.
    #expect(schedule.sent(at: at(500), gap: .milliseconds(4)) == nil)
    #expect(schedule.sent(at: at(500), gap: .milliseconds(4)) == nil)
    #expect(schedule.sent(at: at(500), gap: .milliseconds(4)) == .milliseconds(2))
  }

  @Test("a piece never starts further ahead than a wait, so no wait is longer than its gap and 2 ms")
  func neverFurtherAhead() {
    var schedule = PaceSchedule<ManualClock.Instant>()
    _ = schedule.sent(at: at(0), gap: .milliseconds(50))
    // A piece that left before the one before it was due, as when a sleep returned early.
    #expect(schedule.sent(at: at(10), gap: .milliseconds(50)) == .milliseconds(52))
  }
}
