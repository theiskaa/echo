import EchoLink

/// When everything a viewer holds down here is let go of because it fell silent, as one that lost its power or its
/// network does: once a silence, after the ``ComeBack/silence`` it gives a link itself. QUIC ends the link only after
/// 30 s, and a key held till then is held for the person here too.
struct ViewerSilence {
  // When the viewer was last heard, until what it held is let go of; nil before it was heard at all, too.
  private var heardAt: Duration?

  /// The viewer said something.
  ///
  /// - Parameter now: When, on the session's clock.
  mutating func heard(at now: Duration) {
    heardAt = now
  }

  /// Whether what the viewer holds is let go of now.
  ///
  /// - Parameter now: The time now, on the same clock.
  /// - Returns: Whether it is: once, until the viewer is heard again.
  mutating func letsGo(at now: Duration) -> Bool {
    guard let heardAt, now - heardAt >= ComeBack.silence else {
      return false
    }
    self.heardAt = nil
    return true
  }
}
