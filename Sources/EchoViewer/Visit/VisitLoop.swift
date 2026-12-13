import EchoLink

/// A visit's sessions, one after another: each runs until its link ends, then ``ReconnectRule`` says whether to try
/// again, or until it hands over to a standby link that connected while its own was silent, which the next session
/// runs on at once. Every step first asks whether the visit is still the current one, so a visit the person
/// disconnected, or replaced, never changes what the next one shows.
public struct VisitLoop {
  /// One session, on the standby link the last one handed over or, when nil, on a link of its own; nil once the visit
  /// is over.
  public typealias Attempt = (_ standby: Link?) async -> SessionEnd?

  let rule: ReconnectRule
  /// Waits between tries; the clock's sleep outside tests.
  let pause: (Duration) async throws -> Void
  /// The time now, from any fixed point.
  let now: () -> Duration

  /// Creates the loop.
  ///
  /// - Parameters:
  ///   - rule: When a dropped link is tried again.
  ///   - pause: Waits between tries.
  ///   - now: The time now, from any fixed point.
  public init(rule: ReconnectRule, pause: @escaping (Duration) async throws -> Void, now: @escaping () -> Duration) {
    self.rule = rule
    self.pause = pause
    self.now = now
  }

  /// Connects until the rule ends the visit.
  ///
  /// - Parameters:
  ///   - isCurrent: Whether the visit is still the one shown.
  ///   - attempt: One session.
  ///   - watched: What the visit showed when the link ended, if the Mac had let this one in.
  ///   - pausing: Called as a session that was let in ends and the visit goes on, handed over or before a wait to try
  ///     again, with what the visit showed, while it is current: its picture pauses until the next session draws.
  /// - Returns: How the visit ended, or nil when it stopped being current or was cancelled.
  public func run(
    isCurrent: () -> Bool,
    attempt: Attempt,
    watched: () -> Watching?,
    pausing: (Watching) -> Void
  ) async -> ViewerEnding? {
    var tries = VisitTries()
    var standby: Link?
    while isCurrent(), !Task.isCancelled {
      let attempted = await attempt(standby.take())
      guard let end = attempted, isCurrent() else {
        Self.discard(standbyOf: attempted)
        return nil
      }
      let at = now()
      let wasIn = watched()
      let ended: ReconnectRule.End
      switch end {
      case .handedOver(let link, let lasted):
        guard tries.handedOver(after: lasted, showing: wasIn, at: at, lasting: rule.lasting) else {
          link.discard()
          return .cantReach(afterDrop: true)
        }
        // A standby connects only once the Mac let this one in, so there is always a picture to pause.
        if let wasIn {
          pausing(wasIn)
        }
        standby = link
        continue
      case .givenUp(let lasted):
        ended = tries.ended(.closed, inFor: lasted, givenUp: true, showing: wasIn, at: at)
      case .ended(let error, let lasted):
        ended = tries.ended(error, inFor: lasted, givenUp: false, showing: wasIn, at: at)
      }
      switch rule.next(after: ended) {
      case .end(let ending):
        return ending
      case .retry(let after):
        // The rule tries again only after the Mac let this one in, so there is always a picture to pause.
        if let wasIn {
          pausing(wasIn)
        }
        guard (try? await pause(after)) != nil, isCurrent() else {
          return nil
        }
        // A wait that woke late starts no try past the time tries last, as a Stop on the Mac holds only that long.
        guard ended.since + (now() - at) < rule.lasting else {
          return .cantReach(afterDrop: true)
        }
      }
    }
    standby?.discard()
    return nil
  }

  // A standby a visit no longer goes on with is let go, unless the other Mac ended it.
  private static func discard(standbyOf end: SessionEnd?) {
    if case .handedOver(let link, _) = end {
      link.discard()
    }
  }
}
