import EchoWire

/// The pointer's moves on their way to the shared Mac, paced to this screen's refresh while they keep coming: a move
/// sooner than three quarters of a refresh after the last one that went waits until a whole refresh after it, and a
/// newer one meanwhile takes its place, so sustained motion sends the newest point and never a trail, and moves alone
/// go no more than one each three quarters of a refresh. The move waiting goes before anything else that goes, so a
/// button, a scroll's start or a key never lands ahead of the last true point, and goes at once when the motion ends.
/// The first move after a button goes down goes at once, so a drag starts where it was aimed. Times are the outbox's
/// own. Pure.
struct MovePacing {
  /// How long after the last a move that waits goes: a refresh of a 120 Hz screen, the fastest this device or a Mac
  /// draws, so a move never waits longer than the screen takes to show it.
  static let refresh = Duration.microseconds(8_333)

  // How much sooner than a refresh after the last a move still goes at once: a quarter of one, 2.08 ms, so a move
  // that comes up to that early, or one of 125 a second, is not held. A held move goes by a wake, 1 to 2 ms late,
  // and so holds the move after it too. Measured on issBook (M5 Pro, macOS 27.0.1) through the outbox on the real
  // clock, optimized build, 120 moves a second alone on a beat even to half a millisecond: without it the median move
  // waited about 3 ms, the 95th percentile 7.5 ms, and about a tenth never went; with it 0.03 ms, 0.08 ms and 0.1%.
  // Its cost: a mouse that reports 1,000 times a second sends 143 to 146 moves a second where it sent 113, and a
  // faster one up to 160, one each 6.25 ms. That is for moves alone: anything else sent takes the move held with it
  // and is counted from, so over a picture of 60 frames a second, each acknowledged, that mouse sends 180 where it
  // sent 120.
  private static let slack = refresh / 4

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
    if let lastWent, !pressed, now - lastWent < Self.refresh - Self.slack {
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
