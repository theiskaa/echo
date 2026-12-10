/// How evenly a capped viewer's new pictures went over the last second, for the log: the gaps between their capture
/// times, how many there were, the median and the one a twentieth are longer than, how many were too long for the cap,
/// longer than its gap and half a capture interval, and how many were short, under its gap less that half. A short gap
/// is no hitch: the last picture of a burst goes by the wake, a gap after the one before it went, though it was
/// captured sooner. Each gap is judged by the cap its picture went under. So a hitch under a cap can be read on the
/// shared Mac, where the viewer only counts frames a second.
///
/// A gap of more than twice the cap's is the screen resting between two changes, not a picture late, and a key frame
/// goes whenever the viewer asks, so neither is a gap of motion: both are left out.
struct SpacingTally {
  private static let every: UInt64 = 1_000_000_000
  // The longest gap that still counts as motion, in the cap's gaps.
  private static let motion: UInt64 = 2

  private var since: UInt64?
  // The capture time of the last new picture that went.
  private var last: UInt64?
  private var gaps: [UInt64] = []
  private var tooLong = 0
  private var short = 0

  /// A new picture left.
  ///
  /// - Parameters:
  ///   - capturedAt: When it was on the screen.
  ///   - key: Whether it was a key frame, which the cap doesn't time.
  ///   - now: Host time.
  ///   - gap: The time between two new pictures the viewer's cap asked for as it went.
  ///   - slack: How far either side of that gap one may fall.
  mutating func sent(capturedAt: UInt64, key: Bool, at now: UInt64, gap: UInt64, slack: UInt64) {
    defer { last = capturedAt }
    guard !key, let last, capturedAt > last else {
      return
    }
    since = since ?? now
    let length = capturedAt - last
    guard length <= Self.motion * gap else {
      return
    }
    gaps.append(length)
    if length > gap + slack {
      tooLong += 1
    } else if length + slack < gap {
      short += 1
    }
  }

  /// The line for the second just ended, once a second has passed since its first gap; nil until then, and for a
  /// second with no gap of motion in it.
  ///
  /// - Parameter now: Host time.
  /// - Returns: The line, after which the tally starts over, keeping the last picture's time.
  mutating func line(at now: UInt64) -> String? {
    guard let since, now >= since + Self.every else {
      return nil
    }
    defer {
      self.since = nil
      gaps = []
      tooLong = 0
      short = 0
    }
    guard !gaps.isEmpty else {
      return nil
    }
    let moving = gaps.sorted()
    let median = Self.milliseconds(moving[moving.count / 2])
    let slowest = Self.milliseconds(moving[(moving.count - 1) * 19 / 20])
    return "\(moving.count) gaps, median \(median) ms, p95 \(slowest) ms, \(tooLong) too long, \(short) short"
  }

  // To the nearest millisecond.
  private static func milliseconds(_ ns: UInt64) -> UInt64 {
    (ns + 500_000) / 1_000_000
  }
}
