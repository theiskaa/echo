/// How much sound should wait here before it plays, from how unevenly the packets arrive: each packet's arrival
/// against the moment the other Mac captured its first sample, over the last few seconds. The spread between the
/// earliest and the latest of those, a packet's length and a little more is what keeps sound going through the
/// network's unevenness; it starts at ``least`` and never goes past ``most``. It grows at once, as a late packet would
/// cut the sound, and shrinks slowly, a millisecond a second, as the network often stalls again soon after. Arrivals
/// older than ``spans`` seconds no longer count, however long the sound was silent.
struct SoundJitter: Sendable {
  /// The least that waits: enough for a device that plays 20 ms at a time to never run dry on a steady network.
  static let least = 60 * framesPerMillisecond
  /// The most that waits, so sound never falls far behind the picture.
  static let most = 150 * framesPerMillisecond
  /// What is added to the spread for the device's own unevenness: 10 ms.
  static let spare = 10 * framesPerMillisecond
  /// How long arrivals count: as many seconds as there are spans.
  static let spans = 8
  /// How much the aim may shrink each second, in frames: a millisecond's.
  static let shrinkPerSecond = framesPerMillisecond

  private static let framesPerMillisecond = 48
  private static let span = Duration.seconds(1)

  /// A packet's length, in frames.
  let packetFrames: Int
  // The frames to keep waiting now, shrinking a fraction of a frame at a time.
  private var exact = Double(least)
  // The earliest and latest arrival of each span, newest last, in nanoseconds against the capture's clock.
  private var spreads: [(start: Duration, early: Int64, late: Int64)] = []
  private var aimedAt: Duration?

  /// A measure for packets of this many frames.
  ///
  /// - Parameter packetFrames: A packet's length, in frames.
  init(packetFrames: Int) {
    self.packetFrames = max(packetFrames, 0)
  }

  /// The frames to keep waiting now.
  var aim: Int {
    Int(exact)
  }

  /// The frames to keep waiting now for a speaker that plays this many at once: never less than those, a packet and
  /// ``spare`` more, so a speaker that plays much at a time doesn't run dry on a steady network.
  ///
  /// - Parameter frames: The most frames the speaker played at once.
  /// - Returns: The frames, at most ``most``.
  func aim(rendering frames: Int) -> Int {
    min(max(aim, frames + packetFrames + Self.spare), Self.most)
  }

  /// The frames waiting what arrived so far calls for, before it is bounded and shrunk.
  var needed: Int {
    let earliest = spreads.map(\.early)
      .min()
    let latest = spreads.map(\.late)
      .max()
    guard let early = earliest, let late = latest else {
      return Self.least
    }
    // Wrapping, and bounded before it is scaled: clocks that jumped read as the most there is.
    let nanoseconds = late &- early
    let milliseconds = nanoseconds < 0 ? Int64(Self.most) : min(nanoseconds / 1_000_000, Int64(Self.most))
    return Int(milliseconds) * Self.framesPerMillisecond + packetFrames + Self.spare
  }

  /// Takes in a packet's arrival.
  ///
  /// - Parameters:
  ///   - captured: When its first sample was captured, in nanoseconds on the other Mac's clock.
  ///   - now: When it arrived, on this device's clock.
  mutating func arrived(captured: UInt64, at now: Duration) {
    let nanoseconds = now.components.seconds &* 1_000_000_000 &+ now.components.attoseconds / 1_000_000_000
    let transit = nanoseconds &- Int64(truncatingIfNeeded: captured)
    spreads.removeAll { now - $0.start >= Self.span * Self.spans }
    if let last = spreads.last, now - last.start < Self.span {
      spreads[spreads.count - 1].early = min(last.early, transit)
      spreads[spreads.count - 1].late = max(last.late, transit)
    } else {
      spreads.append((now, transit, transit))
      if spreads.count > Self.spans {
        spreads.removeFirst()
      }
    }
    let needed = Double(min(max(needed, Self.least), Self.most))
    defer { aimedAt = now }
    guard needed < exact, let aimedAt else {
      exact = max(exact, needed)
      return
    }
    let seconds = max((now - aimedAt) / .seconds(1), 0)
    exact = max(needed, exact - seconds * Double(Self.shrinkPerSecond))
  }
}
