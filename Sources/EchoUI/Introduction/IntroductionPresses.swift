/// Which presses on the introduction count: none before what plays over it has opened, and none for a double click's
/// time after what a press lands on changed, as the second press of a double one lands on whatever came there. Pure.
struct IntroductionPresses {
  /// What a press may land on, whatever the words round it say.
  struct Ground: Equatable {
    private let step: IntroductionStep
    private let main: MainEvent?
    private let quiet: MainEvent?
    private let rows: [String]
    fileprivate let hasOpened: Bool

    /// Reads it off a page.
    ///
    /// - Parameters:
    ///   - frame: The page's frame, with the buttons at its foot, which are never the page's own while a Mac is paired
    ///     over it.
    ///   - rows: The Macs listed in its middle, from the top.
    ///   - hasOpened: Whether nothing plays over the page any more.
    init(frame: IntroductionFrameState, rows: [String], hasOpened: Bool) {
      step = frame.step
      main = frame.main?.event
      quiet = frame.quiet?.event
      self.rows = rows
      self.hasOpened = hasOpened
    }
  }

  private var ground: Ground?
  private var settled: ContinuousClock.Instant?

  /// Takes in what a press lands on now. The same as before leaves presses as they were.
  ///
  /// - Parameters:
  ///   - new: What it lands on.
  ///   - now: When it came.
  mutating func land(on new: Ground, at now: ContinuousClock.Instant) {
    guard new != ground else {
      return
    }
    ground = new
    settled = now
  }

  /// Whether a press counts.
  ///
  /// - Parameter now: When it is made.
  /// - Returns: Whether to do what it asks.
  func count(at now: ContinuousClock.Instant) -> Bool {
    guard let ground, ground.hasOpened, let settled else {
      return false
    }
    return settled.duration(to: now) > ViewerLayout.footSettles
  }
}
