import EchoLink

/// What a visit does when its link ends: a drop after the Mac let this one in is tried again at once, then every two
/// seconds for two minutes; anything else ends the visit. A link given up after a silence waits for its first try
/// too, as a standby was dialled each second already. An end that follows Screen Recording off there is Echo reopening
/// there, as turning it on makes it do: it is tried again too, never at once, as the copy there is still quitting.
/// Another account in front there ends it whatever came before: who answers next is that account's Echo, with another
/// key.
public struct ReconnectRule: Sendable {
  /// What to do next.
  public enum Step: Equatable, Sendable {
    /// Wait this long, then connect again.
    case retry(after: Duration)
    /// End the visit.
    case end(ViewerEnding)
  }

  /// The time between tries.
  public static let every = Duration.seconds(2)
  /// How long a visit tries after a drop, as the shared Mac expects it to (``ComeBack``).
  public static let lasting = ComeBack.tries

  var every = ReconnectRule.every
  var lasting = ReconnectRule.lasting

  /// The rule as Echo uses it.
  public init() {}

  /// A link's end, and where the visit's tries stood at it.
  struct End: Equatable {
    /// Why it ended.
    var error: LinkError
    /// Whether the Mac had let this one in.
    var wasIn: Bool
    /// Whether the person there ended the session.
    var stopped: Bool
    /// Whether Echo is reopening on the other Mac after Screen Recording was turned on there, so an end, even its
    /// goodbye, is the copy there quitting.
    var reopening: Bool
    /// How long ago the link first dropped, while trying again.
    var since: Duration
    /// The tries since it dropped: the first goes at once, as most drops are a link that died while the path is fine.
    var tries: Int
    /// Whether the link was given up after a silence, standbys tried meanwhile.
    var givenUp: Bool
    /// Whether another account came in front there.
    var otherAccount: Bool
  }

  /// The next step after a link ended.
  ///
  /// - Parameter end: How it ended, and where the visit's tries stood.
  /// - Returns: Whether to connect again, and when.
  func next(after end: End) -> Step {
    if end.otherAccount {
      return .end(.otherAccount)
    }
    if end.stopped, !end.reopening {
      return .end(.stopped)
    }
    let ending = ViewerEnding(end.error)
    // A real answer from the Mac, such as a no or another key, ends the visit even while it reopens. Tailscale off here
    // is no answer: the Mac may yet be back on this network. A list this device couldn't save may be saved next time.
    guard end.wasIn, [.cantReach(afterDrop: false), .tailscaleOff, .unsaved].contains(ending) else {
      return .end(ending)
    }
    let after = end.tries == 0 && !end.reopening && !end.givenUp ? Duration.zero : every
    // No try starts past the two minutes, so a Mac's Stop, held a little longer than them, outlasts every try.
    guard end.since + after < lasting else {
      return .end(ending == .unsaved ? .unsaved : .cantReach(afterDrop: true))
    }
    return .retry(after: after)
  }

  /// Whether an end is Echo reopening on the other Mac: the person there ended nothing, but turned on Screen
  /// Recording, which makes Echo quit and open again.
  ///
  /// - Parameter watching: What the visit showed when the link ended.
  /// - Returns: Whether it ended while the Mac couldn't share its screen.
  public static func reopens(_ watching: Watching?) -> Bool {
    watching?.ended == true && watching?.pictureProblem == .screenRecordingOff
  }
}
