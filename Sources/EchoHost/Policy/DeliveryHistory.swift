/// What the viewer acknowledged receiving over the last two seconds, and the side bytes that left beside it: what
/// ``LinkEstimate`` times the link's delivery from. It keeps the observations and works out what they say; the
/// estimate decides what to send at.
struct DeliveryHistory {
  /// How long frames and side bytes are kept: two seconds, so a link that slows is followed quickly.
  static let memory: UInt64 = 2_000_000_000
  /// Delivery is timed over at least this long: longer than a hold of a Mac on 2.4 GHz Wi-Fi (80–110 ms), so a clump
  /// it lets go at once is counted with the wait before it.
  static let span: UInt64 = 150_000_000
  // A span sent at less than this share of the rate to send at was idle, so what it delivered says only that the link
  // carries at least that much: it may raise the rate, never lower it.
  private static let idle = 0.5
  // Frames arriving at most this share of the rate they left at: the link is behind, not keeping up.
  private static let behind = 0.75
  // How recently frames arrived, and how many, to say what the viewer is receiving now.
  private static let deliveredOver: UInt64 = 500_000_000
  private static let deliveredAtLeast = 4

  private struct Acknowledged {
    // Host time its acknowledgement arrived.
    let at: UInt64
    // Host time it left.
    let sentAt: UInt64
    // Viewer time it arrived.
    let received: UInt64
    let bytes: Int
  }

  // Frames the viewer acknowledged in the last two seconds, oldest first.
  private var acknowledged: [Acknowledged] = []
  // Side bytes that left in the last two seconds, by when, oldest first: they cross the link with the frames, so what
  // it delivered over a span counts them too, or a link carrying a file beside the picture would look slower than it
  // is.
  private var sides: [(at: UInt64, bytes: Int)] = []

  /// One frame the viewer received; those acknowledged more than two seconds before it go.
  ///
  /// - Parameters:
  ///   - frame: How it got there.
  ///   - at: Host time the acknowledgement arrived.
  mutating func add(_ frame: Delivery, at: UInt64) {
    let sentAt = at &- frame.trip
    acknowledged.append(Acknowledged(at: at, sentAt: sentAt, received: sentAt &+ frame.delay, bytes: frame.bytes))
    acknowledged.removeAll { $0.at + Self.memory < at }
  }

  /// Side bytes left on the link beside the frames; those that left more than two seconds before go.
  ///
  /// - Parameters:
  ///   - bytes: How many.
  ///   - at: When they left, in host time.
  mutating func sideSent(_ bytes: Int, at: UInt64) {
    sides.append((at, bytes))
    sides.removeAll { $0.at + Self.memory < at }
  }

  /// Bytes the viewer received since the latest earlier frame that arrived at least `span` before the last one, over
  /// that time or the time they took to leave, whichever is longer: frames a radio held and let go together arrive in
  /// a moment, but left over the whole hold. Nil until a span has passed, and for a span sent too slowly to say more
  /// than that the link carries what little was sent.
  ///
  /// - Parameters:
  ///   - sending: The rate to send at now, in bytes a second.
  ///   - delivered: What the link is believed to deliver, which a span sent slowly may still raise.
  /// - Returns: The rate, and whether the frames arrived at most `behind` of the rate they left at: the link behind,
  ///   rather than carrying what was sent.
  func sample(sending: Int, delivered: Int) -> (rate: Int, behind: Bool)? {
    guard let latest = acknowledged.last else {
      return nil
    }
    var bytes = 0
    for index in stride(from: acknowledged.count - 2, through: 0, by: -1) {
      let earlier = acknowledged[index]
      bytes += acknowledged[index + 1].bytes
      let received = Int64(bitPattern: latest.received &- earlier.received)
      guard received >= Int64(Self.span) else {
        continue
      }
      // Side bytes that left between the two frames went ahead of the later one, so they had arrived when it did.
      bytes += sides.reduce(0) { $0 + ($1.at > earlier.sentAt && $1.at <= latest.sentAt ? $1.bytes : 0) }
      let left = latest.sentAt > earlier.sentAt ? latest.sentAt - earlier.sentAt : 0
      let rate = Int(Double(bytes) * 1_000_000_000 / Double(max(UInt64(received), left)))
      let leaving = Double(bytes) * 1_000_000_000 / Double(max(left, 1))
      guard leaving >= Double(sending) * Self.idle || rate > delivered else {
        return nil
      }
      return (rate, Double(rate) <= leaving * Self.behind)
    }
    return nil
  }

  /// Bytes a second the viewer received over the last half second, when the link is behind: they arrived at most
  /// `behind` of the rate they left at.
  ///
  /// - Parameter at: Host time now.
  /// - Returns: The rate; nil when the link keeps up, or there are too few frames to say.
  func arriving(at: UInt64) -> Double? {
    let recent = acknowledged.filter { $0.at + Self.deliveredOver >= at }
    guard recent.count >= Self.deliveredAtLeast, let first = recent.first, let last = recent.last, last.at > first.at,
      last.sentAt > first.sentAt
    else {
      return nil
    }
    let bytes = Double(
      recent.dropFirst()
        .reduce(0) { $0 + $1.bytes }
    )
    let arriving = bytes * 1_000_000_000 / Double(last.at - first.at)
    let leaving = bytes * 1_000_000_000 / Double(last.sentAt - first.sentAt)
    return arriving <= leaving * Self.behind ? arriving : nil
  }
}
