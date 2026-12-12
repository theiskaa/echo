/// The on-screen keyboard's Delete held, as one held Delete on the Mac. The keyboard is the system's: Echo never sees
/// the finger land on its Delete or lift, only one `deleteBackward()` for each step, the first as the finger lands and
/// more while it stays. So calls that come close together are one run: the first sends Delete's down, each next one the
/// down again, which the Mac marks as a repeat, and the up goes when the run ends: at any other input, a let go, the
/// keyboard going, or a wait with no call. One Delete goes for each call, never more, so nothing is deleted past what
/// the person saw, and the pace stays the keyboard's own. A call that must go alone, as one a modifier held once goes
/// with, is a whole press of its own (``tap()``). Pure.
nonisolated struct DeleteRun: Equatable {
  /// What goes to the Mac for Delete.
  enum Step: Equatable {
    /// Delete goes down: a run begins.
    case down
    /// Delete goes down again, as a held key repeats.
    case again
    /// Delete comes up: the run ended.
    case up
  }

  /// How long after a run's first call it ends with no other: twice the pause the keyboard is assumed to make before
  /// its Delete repeats, about 500 ms. Provisional, to be checked on a device: a debug build logs each call's time.
  static let firstWait = Duration.milliseconds(1_000)
  /// How long after a later call the run ends with no other: twice the gap the keyboard is assumed to leave between
  /// repeats, about ten a second. Provisional, to be checked on a device: a debug build logs each call's time.
  static let wait = Duration.milliseconds(200)

  /// When the run ends with no call before it; nil while there is no run.
  private(set) var ends: Duration?
  /// How many calls the run under way, or the last, has had.
  private(set) var calls = 0
  #if DEBUG
    /// How many runs have begun, the one under way among them, for the debug build's log alone.
    private(set) var runs = 0
  #endif

  /// Whether a run is under way, so Delete is down on the Mac.
  var isRunning: Bool {
    ends != nil
  }

  /// A Delete call from the keyboard: a run whose wait passed ends first, then this one begins a run or carries it on.
  ///
  /// - Parameter now: When it came, on the keys' clock.
  /// - Returns: What goes to the Mac, in order.
  mutating func call(at now: Duration) -> [Step] {
    var steps = tick(at: now)
    if ends == nil {
      #if DEBUG
        runs += 1
      #endif
      calls = 0
      steps.append(.down)
    } else {
      steps.append(.again)
    }
    calls += 1
    ends = now + (calls == 1 ? Self.firstWait : Self.wait)
    return steps
  }

  /// The time is `now`: a run whose wait passed with no call ends.
  ///
  /// - Parameter now: The time now, on the keys' clock.
  /// - Returns: Delete's up, if the run ended.
  mutating func tick(at now: Duration) -> [Step] {
    guard let ends, now >= ends else {
      return []
    }
    return end()
  }

  /// A Delete call that goes as a whole press of its own, down and up, as one a modifier held once goes with, which
  /// is for that one Delete only: a run under way ends first.
  ///
  /// - Returns: What goes to the Mac, in order.
  mutating func tap() -> [Step] {
    let steps = end()
    #if DEBUG
      runs += 1
    #endif
    calls = 1
    return steps + [.down, .up]
  }

  /// The run ends now, as other input came, the keyboard went or everything was let go.
  ///
  /// - Returns: Delete's up, if a run was under way.
  mutating func end() -> [Step] {
    guard ends != nil else {
      return []
    }
    ends = nil
    return [.up]
  }
}
