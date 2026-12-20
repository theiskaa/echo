import EchoLink

extension SessionEnd {
  /// How a session ended, from how its visit did, what its link came to and the standby in hand: a standby takes over
  /// even when another task ended the session first, but never once the Mac ended the visit, as by a goodbye or a
  /// Stop there, when it is let go instead.
  ///
  /// - Parameters:
  ///   - visited: How the visit ended.
  ///   - inFor: How long the Mac had let this one in; nil when it never did.
  ///   - givenUp: Whether the link was given up as silent.
  ///   - standby: The standby in hand, if any.
  ///   - macEnded: Whether the Mac ended the visit.
  /// - Returns: The end, and the standby to let go, if one is in hand and doesn't take over.
  static func after(
    _ visited: Result<Void, LinkError>,
    inFor: Duration?,
    givenUp: Bool,
    standby: Link?,
    macEnded: Bool
  ) -> (end: SessionEnd, letGo: Link?) {
    if let standby, let inFor, !macEnded {
      return (.handedOver(standby, inFor: inFor), nil)
    }
    let end: SessionEnd =
      switch (visited, inFor) {
      case (.failure(.closed), let inFor?) where givenUp: .givenUp(inFor: inFor)
      case (.failure(let error), _): .ended(error, inFor: inFor)
      case (.success, _): .ended(.closed, inFor: inFor)
      }
    return (end, standby)
  }
}
