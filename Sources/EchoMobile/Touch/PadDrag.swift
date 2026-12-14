/// The primary button's life across Trackpad mode's strokes on the pad, as a Mac's trackpad drags. A real tap of one
/// finger arms the next touch for ``armWindow``; that touch, resting, is prepared (``OneFinger``), and moving on it
/// commits a drag, whose lift keeps the button down for ``grace`` so a finger coming back carries the same press on,
/// and a still tap meanwhile drops it. The single hold presses at once and its lift lets go at once. With the drag lock
/// on, a drag that moved holds after the lift until a tap drops it; a still press never locks. Another finger landing
/// on a held button lets it go, and every let go forgets it all. This decides; the input presses and releases. Pure.
nonisolated struct PadDrag {
  /// What a tap of the pad does.
  enum Tap: Equatable {
    /// It clicks, as any tap.
    case clicks
    /// It drops the held button, and clicks nothing.
    case drops
  }

  /// What the pad shows of the button: blue only while it is down, so nothing says held during a pause.
  enum Shown: Equatable {
    /// Nothing is held.
    case free
    /// A finger carries the press.
    case carried
    /// A drag's press with no finger, until its grace ends.
    case grace(ends: Duration)
    /// A drag's press the lock holds, with no finger, until a tap.
    case locked
  }

  /// Which press a finger carries.
  enum Press: Equatable {
    /// The single hold's.
    case hold
    /// A drag's, in the stroke that began it.
    case drag
    /// A drag's, carried on by a finger that came back to it.
    case regrip
  }

  /// How long after a tap's lift the next touch may land and still be armed for a drag. Trials weigh 250, 350 and
  /// 450 ms.
  static let armWindow = Duration.milliseconds(350)
  /// How long a drag's button stays down after its finger lifts, for the finger to come back. Trials weigh 350 and
  /// 600 ms.
  static let grace = Duration.milliseconds(350)

  private enum Held: Equatable {
    // The single hold's press, while its finger is down, and whether it moved.
    case press(moved: Bool)
    // A drag's press, while a finger carries it.
    case drag
    // A drag's press with no finger, until this time.
    case grace(until: Duration)
    // A drag's press a finger came back to, landed then, with the end of the grace it came back within, none under
    // the lock, and whether it moved.
    case regrip(landed: Duration, graceEnds: Duration?, moved: Bool)
    // A drag the lock holds until a tap.
    case locked
  }

  private var armedUntil: Duration?
  private var held: Held?

  /// Whether the button is down.
  var holds: Bool {
    held != nil
  }

  /// What the pad shows of the button now.
  var shown: Shown {
    switch held {
    case nil: .free
    case .press, .drag, .regrip: .carried
    case .grace(let until): .grace(ends: until)
    case .locked: .locked
    }
  }

  /// Whether the lock holds the button, with a finger on it or none: a lift leaves it down until a tap.
  var locked: Bool {
    switch held {
    case .locked, .regrip(_, nil, _): true
    default: false
    }
  }

  /// The press a finger carries now; nil while none does.
  var press: Press? {
    switch held {
    case .press: .hold
    case .drag: .drag
    case .regrip: .regrip
    case .grace, .locked, nil: nil
    }
  }

  /// When the button drops with no finger telling it: a grace's end, or a still touch's that came back.
  var deadline: Duration? {
    switch held {
    case .grace(let until): until
    case .regrip(let landed, let graceEnds?, false): max(graceEnds, landed + OneFinger.tapTime)
    default: nil
    }
  }

  /// A first finger landed on the pad, anywhere on it, so even the corner carries a held drag on.
  ///
  /// - Parameters:
  ///   - time: When, on the touches' clock.
  ///   - arms: Whether a tap just before may arm it: its stroke is the primary button's.
  /// - Returns: What its stroke may become: carrying a held drag on, armed by a tap just before, or free.
  mutating func landed(at time: Duration, arms: Bool = true) -> OneFinger.Role {
    defer { armedUntil = nil }
    switch held {
    case .grace(let until):
      held = .regrip(landed: time, graceEnds: until, moved: false)
      return .regrip
    case .locked:
      held = .regrip(landed: time, graceEnds: nil, moved: false)
      return .regrip
    default:
      return arms && armedUntil.map { time <= $0 } == true ? .armed : .free
    }
  }

  /// A tap of the pad.
  ///
  /// - Returns: Whether it clicks or drops the button held.
  mutating func tapped() -> Tap {
    guard held != nil else {
      return .clicks
    }
    held = nil
    return .drops
  }

  /// A tap clicked: one finger's primary click on the pad arms the next touch until the window ends; any other click
  /// arms nothing.
  ///
  /// - Parameters:
  ///   - arms: Whether it was one finger's primary click on the pad.
  ///   - time: When it lifted, on the touches' clock.
  mutating func clicked(arms: Bool, at time: Duration) {
    armedUntil = arms ? time + Self.armWindow : nil
  }

  /// Something else went, a move, a zoom, a key or another display: no touch is armed any longer.
  mutating func disarm() {
    armedUntil = nil
  }

  /// The single hold pressed.
  mutating func pressed() {
    held = .press(moved: false)
  }

  /// A prepared touch moved past the commit distance: the drag's button went down.
  mutating func committed() {
    held = .drag
  }

  /// The button went down with no finger, as VoiceOver's Start Drag asks: the lock holds it until a tap or a drop.
  mutating func startedByAction() {
    armedUntil = nil
    held = .locked
  }

  /// The pad's finger moved its pointer, the button held or not.
  mutating func moved() {
    armedUntil = nil
    switch held {
    case .press: held = .press(moved: true)
    case .regrip(let landed, let graceEnds, _): held = .regrip(landed: landed, graceEnds: graceEnds, moved: true)
    default: break
    }
  }

  /// The pad's finger lifted, unless a tap dropped the button already: a drag waits out its grace, or the lock, and a
  /// single hold's press, or a touch that came back still, lets go.
  ///
  /// - Parameters:
  ///   - locks: Whether the drag lock is on.
  ///   - time: When, on the touches' clock.
  /// - Returns: Whether the button comes up now; never when none was held.
  mutating func lifted(locks: Bool, at time: Duration) -> Bool {
    let was = held
    switch held {
    case .press(let moved):
      held = locks && moved ? .locked : nil
    case .drag, .regrip(_, _, true):
      held = locks ? .locked : .grace(until: time + Self.grace)
    case .regrip(_, let graceEnds, false):
      held = graceEnds == nil ? .locked : nil
    case .grace, .locked, nil:
      break
    }
    return was != nil && held == nil
  }

  /// The time came: a grace with no finger back ends, or a touch that came back and stayed still.
  ///
  /// - Parameter time: Now, on the touches' clock.
  /// - Returns: Whether the button comes up now.
  mutating func woke(at time: Duration) -> Bool {
    guard let deadline, time >= deadline else {
      return false
    }
    held = nil
    return true
  }

  /// Another finger landed, or the stroke was cut short: the button comes up, and nothing is armed.
  ///
  /// - Returns: Whether a button was held, which comes up now.
  mutating func letGo() -> Bool {
    defer { self = PadDrag() }
    return held != nil
  }
}
