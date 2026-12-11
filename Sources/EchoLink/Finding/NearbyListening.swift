import Network

/// How long a look listens on the local network: a moment once its browse is under way, and while the browse waits on
/// Local Network, as the first one does until the person answers the system's alert, until it is under way again, up
/// to a bound. A moment counted from the start would end before the person had read the alert.
struct NearbyListening: Sendable {
  // Bonjour answers within a moment on a local network; what hasn't answered by then isn't listed this time.
  static let moment = Duration.milliseconds(1500)
  // The person answered the alert about 10 s after it showed, on an iPad: twice that, so a browse Local Network keeps
  // refusing is not waited on for long.
  static let bound = Duration.seconds(20)

  // When the browse last got under way, since the look began; nil while it waits.
  private var browsingSince: Duration? = .zero

  /// Whether a browse in a state waits before it can hear any Mac: one not started yet, or one the local network's
  /// policy holds, as before the person answers Local Network's alert. A browse waiting on anything else, such as a
  /// network that is down, doesn't.
  ///
  /// - Parameter state: The browse's state.
  /// - Returns: Whether it waits.
  static func waits(in state: NetworkBrowser<Bonjour>.State) -> Bool {
    switch state {
    case .setup:
      true
    case .waiting(.dns(let code)):
      code == DNSServiceErrorType(kDNSServiceErr_PolicyDenied)
    default:
      false
    }
  }

  /// The browse is now waiting, or under way.
  ///
  /// - Parameters:
  ///   - waits: Whether it waits, as ``waits(in:)`` says.
  ///   - now: How long since the look began.
  mutating func browse(waits: Bool, at now: Duration) {
    if waits {
      browsingSince = nil
    } else if browsingSince == nil {
      browsingSince = now
    }
  }

  /// When the look ends, since it began, as far as is known now: a moment after the browse got under way; while it
  /// waits, a moment from now, as it may get under way meanwhile, and never past the bound.
  ///
  /// - Parameter now: How long since the look began.
  /// - Returns: The end.
  func end(at now: Duration) -> Duration {
    guard let browsingSince else {
      return min(now + Self.moment, Self.bound)
    }
    return browsingSince + Self.moment
  }

  /// Waits until the look ends: until the end ``end(at:)`` gives, read again each time it comes, as a browse that
  /// waited may have got under way meanwhile. A look stopped ends at once.
  ///
  /// - Parameters:
  ///   - end: The look's end as the browse is now, given how long since the look began.
  ///   - now: How long since the look began.
  ///   - sleep: Sleeps until that long after the look began; throws once the look is stopped.
  static func wait(
    end: (Duration) -> Duration,
    now: () -> Duration,
    sleep: (Duration) async throws -> Void
  ) async {
    while true {
      let time = now()
      let ending = end(time)
      guard ending > time else {
        return
      }
      do {
        try await sleep(ending)
      } catch {
        return
      }
    }
  }
}
