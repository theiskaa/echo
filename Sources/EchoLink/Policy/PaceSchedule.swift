/// When each piece of a transfer is due by the side pace.
///
/// Each piece is due a gap after the one before was due, not a gap after it left: time spent sending, reading and past
/// a sleep's end then counts against the gap. Waiting a gap after each piece sent half the pace's rate on a real link,
/// a short sleep alone running 17–40% long (macOS 27). It never starts further ahead than a wait, so the wait stays
/// within one gap however its sleeps return. Times are read on the clock the sender is given, as the time since it
/// began.
struct PaceSchedule {
  /// Waits shorter than this are added up rather than slept one by one: a folder of small files would otherwise sleep
  /// once per entry.
  static let leastWait = Duration.milliseconds(2)

  /// How far behind its schedule the sender may catch up at once, sending without waiting: 10 ms of the rate, so time
  /// lost is made up without a burst in front of a frame.
  static let catchUp = Duration.milliseconds(10)

  // When the next piece is due.
  private var due: Duration?

  /// A schedule with nothing sent yet: the first piece is due at once.
  init() {}

  /// A piece left.
  ///
  /// - Parameters:
  ///   - now: When it left.
  ///   - gap: How long after it the pace lets the next follow.
  /// - Returns: How long to wait before the next piece; nil when it is due sooner than ``leastWait``, so nothing waits.
  mutating func sent(at now: Duration, gap: Duration) -> Duration? {
    let next = min(max(due ?? now, now - Self.catchUp), now + Self.leastWait) + gap
    due = next
    let wait = next - now
    return wait >= Self.leastWait ? wait : nil
  }
}
