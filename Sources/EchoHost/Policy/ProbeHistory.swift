/// The last few seconds of clock probes, which come four a second (``ProbeBeat``), and how much they swing by
/// themselves, as Wi-Fi makes them: the fifth of the way down from the top of them, over their least, once there are
/// enough to say. Worked out as each probe comes, as every frame reads it.
struct ProbeHistory {
  /// How the probes are compared.
  enum Kind {
    /// Round trips, timed on this Mac's clock alone.
    case roundTrip
    /// One-way delays, from this Mac's clock to the viewer's: the clocks differ, so only differences count, taken from
    /// the first probe kept so they stay right across a wrap.
    case oneWay
  }

  // Five seconds of probes.
  private static let kept = 20
  // A swing is read from a second and more of them.
  private static let ready = kept / 4

  private let kind: Kind

  /// The probes kept, oldest first.
  private(set) var samples: [UInt64] = []

  /// How much the probes swing by themselves; none until there are enough.
  private(set) var swing: UInt64 = 0

  /// Whether there are enough probes to read a swing from.
  var isReady: Bool {
    samples.count >= Self.ready
  }

  /// No probes yet.
  ///
  /// - Parameter kind: How they are compared.
  init(_ kind: Kind) {
    self.kind = kind
  }

  /// A probe came, and the oldest goes once more than five seconds of them are kept.
  ///
  /// - Parameter sample: Its round trip or one-way delay.
  mutating func add(_ sample: UInt64) {
    samples.append(sample)
    if samples.count > Self.kept {
      samples.removeFirst()
    }
    swing = isReady ? spread : 0
  }

  // The fifth of the way down from the top over the least.
  private var spread: UInt64 {
    let rank = (samples.count - 1) * 4 / 5
    switch kind {
    case .roundTrip:
      let sorted = samples.sorted()
      return sorted[rank] - sorted[0]
    case .oneWay:
      let first = samples[0]
      let sorted =
        samples.map { Int64(bitPattern: $0 &- first) }
        .sorted()
      // As bit patterns, so differences further apart than half the range never trap: the higher is never below.
      return UInt64(bitPattern: sorted[rank]) &- UInt64(bitPattern: sorted[0])
    }
  }
}
