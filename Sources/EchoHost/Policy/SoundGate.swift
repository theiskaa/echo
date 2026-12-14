import EchoWire

/// Whether a viewer hears this Mac's sound: only when it asked, the person here lets it, the screen is known to be
/// unlocked, and the link carries datagrams. Nothing else opens it, and an ask that comes before the lock is read waits
/// for it.
enum SoundGate {
  /// What a viewer's ask comes to.
  enum Verdict: Equatable {
    /// It asked for none.
    case off
    /// It may not hear this Mac now.
    case denied
    /// It can't, as on a link without datagrams.
    case unavailable
    /// Not yet: the lock isn't read.
    case wait
    /// It hears the sound, in this profile.
    case listen(SoundProfile)
  }

  /// What an ask comes to now.
  ///
  /// - Parameters:
  ///   - asked: The profile the viewer asked for; none to stop.
  ///   - locked: Whether the screen is locked; nil before it was read.
  ///   - allowed: Whether the person here lets this viewer hear the Mac.
  ///   - carries: Whether the link carries datagrams.
  /// - Returns: The verdict.
  static func verdict(asked: SoundProfile?, locked: Bool?, allowed: Bool, carries: Bool) -> Verdict {
    guard let asked else {
      return .off
    }
    guard let locked else {
      return .wait
    }
    guard allowed, !locked else {
      return .denied
    }
    return carries ? .listen(asked) : .unavailable
  }
}
