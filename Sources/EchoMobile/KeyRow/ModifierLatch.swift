import EchoUI

/// One modifier on the keys row, latched as iOS's own Shift is. A tap holds it for the next key, click or scroll; a
/// second tap soon after locks it until it is tapped again; a tap later lets it go. A touch that stays on the key past
/// ``StageGesture/holdTime``, or while another input comes, is a hold: the modifier is down while the finger stays,
/// and the latch is left as it was; so is a touch that ends with no lift. Its key is down on the Mac from the moment a
/// finger lands, so a click there meanwhile is a ⌘-click and menus show their ⌥ items. Pure.
nonisolated struct ModifierLatch {
  // Where taps and uses left it.
  private enum Settled {
    case off
    case once
    case locked
  }

  private var settled = Settled.off
  // When the finger on the key landed, while one is on it.
  private var touched: Duration?
  // Whether the touch on the key is a hold by now, as another input came during it.
  private var holds = false
  // When the tap that made it once lifted.
  private var tapped: Duration?

  /// Where it stands, as the row draws it: held while a finger is on its key.
  var latch: Latch {
    guard touched == nil else {
      return .held
    }
    switch settled {
    case .off: return .off
    case .once: return .once
    case .locked: return .locked
    }
  }

  /// When the finger on its key landed, while it stays alone: nil with no finger on it, or once another input made its
  /// touch a hold.
  var aloneSince: Duration? {
    holds ? nil : touched
  }

  /// Whether its key is down on the Mac: while a finger is on it, or latched.
  var isDown: Bool {
    touched != nil || settled != .off
  }

  /// A finger landed on its key.
  ///
  /// - Parameter time: When.
  mutating func press(at time: Duration) {
    touched = time
    holds = false
  }

  /// The finger lifted. A tap moves the latch on: off to once, once to locked if it came soon after the tap that made
  /// it once and to off otherwise, locked to off. A hold leaves it as it was.
  ///
  /// - Parameter time: When.
  mutating func lift(at time: Duration) {
    guard let touched else {
      return
    }
    self.touched = nil
    guard !holds, time - touched <= StageGesture.holdTime else {
      return
    }
    switch settled {
    case .off:
      settled = .once
      tapped = time
    case .once:
      let soon = tapped.map { touched - $0 <= StageGesture.holdTime } ?? false
      settled = soon ? .locked : .off
    case .locked:
      settled = .off
    }
  }

  /// The touch on its key ended with no lift, as when the system took it or the key went away: it was a hold, and the
  /// latch stays as it was.
  mutating func endTouch() {
    touched = nil
  }

  /// Another input came while a finger is on its key: the touch is a hold.
  mutating func interrupt() {
    if touched != nil {
      holds = true
    }
  }

  /// A key, a click or a scroll went with it: held once, it is let go.
  mutating func use() {
    if settled == .once {
      settled = .off
    }
  }

  /// VoiceOver, Full Keyboard Access or Switch Control pressed its key, whose presses come seconds apart: off to once,
  /// once to locked, locked to off.
  mutating func step() {
    switch settled {
    case .off: settled = .once
    case .once: settled = .locked
    case .locked: settled = .off
    }
  }

  /// Everything was let go: it is off, and no touch on its key counts any more.
  mutating func letGo() {
    self = ModifierLatch()
  }
}
