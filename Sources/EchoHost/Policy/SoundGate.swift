import EchoWire

/// Whether a viewer hears this Mac's sound: only when it asked, the person here lets it, and the screen is known to be
/// unlocked with this account in front. An ask that comes before the lock is read waits for it. Whether the link
/// carries datagrams is asked only after a yes, so an ask that is off or denied never opens the channel.
enum SoundGate {
  /// What a viewer's ask comes to.
  enum Verdict: Equatable {
    /// It asked for none.
    case off
    /// It may not hear this Mac now.
    case denied
    /// Not yet: the lock isn't read.
    case wait
    /// It may hear the sound, in this profile, once the link is found to carry it.
    case listen(SoundProfile)
  }

  /// What an ask comes to now.
  ///
  /// - Parameters:
  ///   - asked: The profile the viewer asked for; none to stop.
  ///   - locked: Whether the screen is locked or another account is in front; nil before it was read.
  ///   - allowed: Whether the person here lets this viewer hear the Mac.
  /// - Returns: The verdict.
  static func verdict(asked: SoundProfile?, locked: Bool?, allowed: Bool) -> Verdict {
    guard let asked else {
      return .off
    }
    guard let locked else {
      return .wait
    }
    guard allowed, !locked else {
      return .denied
    }
    return .listen(asked)
  }
}
