import EchoLink

/// The frames shown lately, and what they add up to: rates over the last second, times over the last five.
struct Stats {
  private static let second: UInt64 = 1_000_000_000
  // Percentiles over five seconds, as the targets are stated; over one second the 95th is just the slowest frame.
  private static let window: UInt64 = 5_000_000_000
  // A frame this long from screen to screen is late: twice the tailnet target's median.
  static let late = Duration.milliseconds(150)

  private var frames: [FrameTiming] = []
  // What had arrived when the data was last worked out, and when that was, so each frame counts in one summary alone.
  private var counted = (bytes: 0, at: UInt64(0))

  /// Counts data from here, as a new link starts, so the time without one isn't counted in.
  ///
  /// - Parameters:
  ///   - now: This Mac's host time.
  ///   - arrived: The bytes of every frame that has arrived so far.
  mutating func begin(at now: UInt64, arrived: Int) {
    counted = (arrived, now)
  }

  /// Adds a frame that reached the screen, and lets go of those older than five seconds, so the list stays small
  /// whether or not anyone reads it.
  ///
  /// - Parameter timing: Its times.
  mutating func add(_ timing: FrameTiming) {
    let stale = frames.prefix { $0.presentedAt + Self.window < timing.presentedAt }
      .count
    frames.removeFirst(stale)
    frames.append(timing)
  }

  /// How many frames are kept.
  var count: Int {
    frames.count
  }

  /// The summary at `now`; frames older than five seconds are let go. Its data is what arrived since the last summary,
  /// or since ``begin(at:arrived:)``, drawn or not.
  ///
  /// - Parameters:
  ///   - now: This Mac's host time.
  ///   - arrived: The bytes of every frame that has arrived so far.
  /// - Returns: The summary, or nil before any frame.
  mutating func summary(at now: UInt64, arrived: Int) -> StatsSummary? {
    let bytesPerSecond = data(at: now, arrived: arrived)
    frames.removeAll { $0.presentedAt + Self.window < now }
    guard let newest = frames.last else {
      return nil
    }
    let lastSecond = frames.filter { $0.presentedAt + Self.second >= now }
    // Sharpening steps show an old picture finer; they say nothing about how fast a new picture arrives.
    let pictures = frames.filter { !$0.sharpening }
    let glass = pictures.map(\.glass)
      .sorted()
    return StatsSummary(
      framesPerSecond: lastSecond.count,
      glass: UpperRank.value(in: glass, percent: 50),
      glassSlowest: UpperRank.value(in: glass, percent: 95),
      late: glass.filter { $0 > Self.late }
        .count,
      encode: Self.median(pictures.map(\.encode)),
      network: Self.median(frames.map(\.network)),
      decode: Self.median(frames.map(\.decode)),
      present: Self.median(frames.map(\.present)),
      bytesPerSecond: bytesPerSecond,
      qp: newest.qp
    )
  }

  // The bytes that arrived since they were last counted, over the time since, as the stats' tick can come late.
  private mutating func data(at now: UInt64, arrived: Int) -> Int {
    defer { counted = (arrived, now) }
    guard now > counted.at else {
      return 0
    }
    let seconds = Double(now - counted.at) / Double(Self.second)
    let rate = Double(arrived - counted.bytes) / seconds
    return Int(rate.rounded())
  }

  private static func median(_ values: [Duration]) -> Duration? {
    UpperRank.value(in: values.sorted(), percent: 50)
  }
}
