/// How evenly a capped viewer's new pictures went over the last second, for the log: the gaps between their capture
/// times, how many there were, the median and the one a twentieth are longer than, and how many fell outside what the
/// cap expects, its gap give or take half a capture interval. So a hitch under a cap can be read on the shared Mac,
/// where the viewer only counts frames a second.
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

  /// A new picture left.
  ///
  /// - Parameters:
  ///   - capturedAt: When it was on the screen.
  ///   - key: Whether it was a key frame, which the cap doesn't time.
  ///   - now: Host time.
  mutating func sent(capturedAt: UInt64, key: Bool, at now: UInt64) {
    defer { last = capturedAt }
    guard !key, let last, capturedAt > last else {
      return
    }
    since = since ?? now
    gaps.append(capturedAt - last)
  }

  /// The line for the second just ended, once a second has passed since its first gap; nil until then, and for a
  /// second with no gap of motion in it.
  ///
  /// - Parameters:
  ///   - now: Host time.
  ///   - gap: The time between two new pictures the viewer's cap asks for.
  ///   - slack: How far either side of it one may fall.
  /// - Returns: The line, after which the tally starts over, keeping the last picture's time.
  mutating func line(at now: UInt64, gap: UInt64, slack: UInt64) -> String? {
    guard let since, now >= since + Self.every else {
      return nil
    }
    let moving = gaps.filter { $0 <= Self.motion * gap }
      .sorted()
    self.since = nil
    gaps = []
    guard !moving.isEmpty else {
      return nil
    }
    let expected = (gap - slack)...(gap + slack)
    let outside = moving.count { !expected.contains($0) }
    let median = Self.milliseconds(moving[moving.count / 2])
    let slowest = Self.milliseconds(moving[(moving.count - 1) * 19 / 20])
    let window = "\(Self.milliseconds(expected.lowerBound)) to \(Self.milliseconds(expected.upperBound)) ms"
    return "\(moving.count) gaps, median \(median) ms, p95 \(slowest) ms, \(outside) outside \(window)"
  }

  // To the nearest millisecond.
  private static func milliseconds(_ ns: UInt64) -> UInt64 {
    (ns + 500_000) / 1_000_000
  }
}
