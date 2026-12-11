/// When typed text waits in the strip rather than going: while the picture is paused, and while the person dictates.
/// Send waits while paused and never goes by itself once the picture is back. Text the strip sent just before a pause
/// was seen may have been dropped there as late, so it comes back to wait, with a note. A pause never empties the
/// strip; only Clear and the end of the visit do. Characters typed straight through aren't kept, as keys aren't. Pure.
nonisolated struct HeldText {
  /// What the strip says under its text.
  enum Note: Equatable {
    /// The picture is paused, so what is typed waits.
    case paused
    /// Text sent just before the pause came back, as it may not have reached the Mac.
    case mayNotHaveReached
  }

  /// How long before a pause is seen text sent from the strip may still have been dropped there: a pause is seen about
  /// a second after the link went quiet. A starting value, not measured.
  static let late = Duration.seconds(2)

  /// Whether the picture is paused.
  private(set) var paused = false
  /// Whether the person dictates, whose words wait until Send.
  private(set) var dictating = false
  // Whether text came back at the last pause and still waits.
  private var cameBack = false
  // What the strip sent, with when, as long as a pause could still bring it back.
  private var sent: [(text: String, at: Duration)] = []

  /// Whether committed text waits instead of going.
  var holds: Bool {
    paused || dictating
  }

  /// What the strip says under its text, if anything.
  var note: Note? {
    paused ? .paused : cameBack ? .mayNotHaveReached : nil
  }

  /// Dictation began or ended.
  ///
  /// - Parameter on: Whether it is under way.
  mutating func dictation(_ on: Bool) {
    dictating = on
  }

  /// The strip sent `text`, at `time`.
  mutating func sent(_ text: String, at time: Duration) {
    sent = sent.filter { time - $0.at <= Self.late } + [(text, time)]
    cameBack = false
  }

  /// The visit was seen to pause at `time`: what the strip sent within ``late`` before comes back, in order.
  ///
  /// - Returns: The text that comes back; empty for none.
  mutating func pause(at time: Duration) -> String {
    paused = true
    let back = sent.filter { time - $0.at <= Self.late }
      .map(\.text)
      .joined()
    sent = []
    cameBack = cameBack || !back.isEmpty
    return back
  }

  /// The picture is back: Send works again, and nothing goes by itself.
  mutating func resume() {
    paused = false
  }

  /// The strip was cleared: its note goes with its text.
  mutating func cleared() {
    cameBack = false
  }

  /// The visit ended: nothing is held for it any more.
  mutating func ended() {
    self = HeldText()
  }
}
