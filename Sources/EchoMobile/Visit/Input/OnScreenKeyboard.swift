/// Where the on-screen keyboard stands for the person at the picture. What asks for it or puts it away is the input's
/// (``StageInput/typing``). Pure.
nonisolated struct OnScreenKeyboard: Equatable {
  /// Where it stands.
  enum Stand {
    /// Not asked for, or put away.
    case away
    /// Up while controlling, or over a pause control comes back from.
    case up
    /// Gone for a moment, while the person talks to type, looks elsewhere or has something over the picture: it comes
    /// back once they are done and control a live picture again.
    case returns
  }

  /// Where it stands.
  private(set) var stand = Stand.away
  /// Whether it came only for the person to fix what they said, and goes again once that is sent or thrown away.
  private(set) var isLent = false

  /// It was asked for: it comes now, or, while the person talks to type, once they are done.
  ///
  /// - Parameter talking: Whether they talk.
  mutating func comes(talking: Bool) {
    stand = talking ? .returns : .up
  }

  /// It comes for the person to fix what they said, only for as long as that takes where it was away.
  mutating func comesToFix() {
    isLent = stand == .away
    stand = .up
  }

  /// It goes for good.
  mutating func goes() {
    self = OnScreenKeyboard()
  }

  /// What it can stand over changed: up, it goes for a moment where it can't stand now, and one gone so is back over
  /// a picture that is live again.
  ///
  /// - Parameters:
  ///   - stands: Whether it can stand now: the stage takes the keys, and the person doesn't talk to type.
  ///   - live: Whether they control the Mac, too.
  mutating func follows(stands: Bool, live: Bool) {
    if stand == .up, !stands {
      stand = .returns
    } else if stand == .returns, live {
      stand = .up
    }
  }
}
