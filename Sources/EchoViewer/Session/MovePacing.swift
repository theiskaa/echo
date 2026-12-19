import EchoWire

/// The pointer's moves on their way to the shared Mac, at most one each refresh of this screen while they keep coming:
/// a move sooner after the last one that went waits for the next refresh, and a newer one meanwhile takes its place, so
/// sustained motion sends the newest point once a refresh and never a trail. The move waiting goes before anything
/// else that goes, so a button, a scroll's start or a key never lands ahead of the last true point, and goes at once
/// when the motion ends. The first move after a button goes down goes at once, so a drag starts where it was aimed.
/// Times are the outbox's own. Pure.
struct MovePacing {
  /// How often a move goes while moves keep coming: a refresh of a 120 Hz screen, the fastest this device or a Mac
  /// draws, so a move never waits longer than the screen takes to show it.
  static let refresh = Duration.microseconds(8_333)

  /// What becomes of a move.
  enum Step: Equatable {
    /// It goes now.
    case goes
    /// It waits until then, unless something sends it sooner or a newer move takes its place.
    case waits(until: Duration)
  }

  // When the last move went; nil before any.
  private var lastWent: Duration?
  // The newest move waiting for its refresh.
  private var held: InputMessage?
  // Whether a button went down since the last move, so the next goes at once.
  private var pressed = false

  /// Whether a move waits.
  var holds: Bool {
    held != nil
  }

  /// A move of the pointer is sent.
  ///
  /// - Parameters:
  ///   - message: The move.
  ///   - now: When.
  /// - Returns: Whether it goes now or waits.
  mutating func moved(_ message: InputMessage, at now: Duration) -> Step {
    if let lastWent, !pressed, now - lastWent < Self.refresh {
      held = message
      return .waits(until: lastWent + Self.refresh)
    }
    pressed = false
    held = nil
    lastWent = now
    return .goes
  }

  /// A move took the place of one still waiting to be read, which counts as one that went now: the refresh is counted
  /// from it, so moves after a stall keep their pace.
  ///
  /// - Parameter now: When.
  mutating func replaced(at now: Duration) {
    pressed = false
    lastWent = now
  }

  /// Something other than a move is sent: the move waiting goes first. A button going down lets the next move go at
  /// once.
  ///
  /// - Parameters:
  ///   - message: What is sent.
  ///   - now: When.
  /// - Returns: The move to send before it; nil with none waiting.
  mutating func before(_ message: InputMessage, at now: Duration) -> InputMessage? {
    let waiting = flush(at: now)
    if case .click(let click) = message, click.down {
      pressed = true
    }
    return waiting
  }

  /// The motion ended, as a finger lifted: the move waiting goes now.
  ///
  /// - Parameter now: When.
  /// - Returns: The move; nil with none waiting.
  mutating func flush(at now: Duration) -> InputMessage? {
    guard let held else {
      return nil
    }
    self.held = nil
    lastWent = now
    return held
  }

  /// The refresh a move waited for may have come.
  ///
  /// - Parameter now: When.
  /// - Returns: The move to send now, if its refresh came; else when to look again, if one still waits.
  mutating func woke(at now: Duration) -> (move: InputMessage?, next: Duration?) {
    guard held != nil, let lastWent else {
      return (nil, nil)
    }
    let due = lastWent + Self.refresh
    guard now >= due else {
      return (nil, due)
    }
    return (flush(at: now), nil)
  }

  /// Everything waiting was dropped: the move held goes nowhere.
  mutating func dropped() {
    held = nil
    pressed = false
  }
}
