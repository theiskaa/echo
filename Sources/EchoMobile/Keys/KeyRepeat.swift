import EchoWire

/// A held key repeating, as a Mac's own keyboard repeats it. iPadOS gives a held key one press and no repeats, and the
/// shared Mac makes none of its own: it marks as a repeat each down for a key already down there. So the iPad sends
/// the downs again: the newest key held repeats, with the modifiers held now, until its up, a new key, or a let go.
nonisolated struct KeyRepeat: Equatable {
  // macOS's own defaults, as a Mac whose Keyboard settings are untouched has them in the I/O Registry: 500 ms before
  // the first repeat (`HIDInitialKeyRepeat`, 500,000,000 ns), then one every 83 ms, twelve a second (`HIDKeyRepeat`,
  // 83,333,333 ns). iPadOS doesn't tell apps the person's own Key Repeat settings; measured on the iPad, they would
  // take these places.
  static let delay = Duration.milliseconds(500)
  static let interval = Duration.nanoseconds(83_333_333)

  private var code: UInt16?
  private var modifiers: Modifiers = []

  /// When the next repeat goes, on the clock the keys came on; nil while no key repeats.
  private(set) var next: Duration?

  /// A key went to the Mac, or the control shortcut was caught here. A key going down starts repeating, and no key
  /// before it repeats any more; its up stops it. A modifier key or Caps Lock never repeats nor stops one: what
  /// repeats goes with the modifiers it leaves held, as a Mac's repeats do. The shortcut never repeats, and stops the
  /// key repeating before it.
  ///
  /// - Parameters:
  ///   - key: The key, with the modifiers it went with.
  ///   - now: When it went.
  ///   - isShortcut: Whether it is the control shortcut, which takes control or gives it back here.
  mutating func note(_ key: Key, at now: Duration, isShortcut: Bool) {
    if isShortcut {
      stop()
    } else if ModifierKeys.isModifier(key.code) {
      modifiers = key.modifiers
    } else if key.down {
      code = key.code
      modifiers = key.modifiers
      next = now + Self.delay
    } else if key.code == code {
      stop()
    }
  }

  /// Nothing repeats any more: everything was let go, as when the stage stopped being key.
  mutating func stop() {
    code = nil
    next = nil
  }

  /// The repeat due by `now`, if one is. Repeats missed while the iPad was busy are skipped, never sent together: a
  /// Mac's own keyboard never sends a burst of them.
  ///
  /// - Parameter now: The time now, on the keys' clock.
  /// - Returns: The key going down again.
  mutating func fire(at now: Duration) -> Key? {
    guard let code, let due = next, now >= due else {
      return nil
    }
    var following = due + Self.interval
    while following <= now {
      following += Self.interval
    }
    next = following
    return Key(code: code, down: true, modifiers: modifiers)
  }
}
