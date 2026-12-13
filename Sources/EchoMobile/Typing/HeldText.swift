/// When typed text waits in the strip rather than going: while the picture is paused, while the person dictates or
/// writes a line in Line, and once where it goes may have changed. Send waits while paused and never goes by itself
/// once the picture is back. What the strip sent just before a pause was seen may have been dropped there as late, so
/// each such send is kept apart from what is typed, as an attempt with whether Return was asked for, to look at, edit
/// again or discard; none ever goes again by itself. A pause never empties the strip; only Clear, a discard and the end
/// of the visit do, and nothing of it is kept on disk. Characters typed straight through aren't kept, as keys aren't.
/// Pure.
nonisolated struct HeldText {
  /// What the strip says under its text.
  enum Note: Equatable {
    /// The picture is paused, so what is typed waits.
    case paused
    /// Where the text goes on the Mac may have changed since it was typed.
    case moved
  }

  /// One send from the strip that may not have reached the Mac.
  struct Attempt: Equatable {
    /// The text it sent.
    var text: String
    /// Whether Return was asked for after it.
    var returned: Bool
  }

  /// How long before a pause is seen text sent from the strip may still have been dropped there: a pause is seen about
  /// a second after the link went quiet. A starting value, not measured.
  static let late = Duration.seconds(2)

  /// Whether the picture is paused.
  private(set) var paused = false
  /// Whether the person dictates, whose words wait until Send.
  var dictating = false
  /// Whether the person writes a line here, in Line, which waits until Insert.
  var line = false
  /// Whether where the waiting text goes on the Mac may have changed since it was typed, as the Mac's focus moved, the
  /// person clicked, control stopped or the picture paused: it never goes by itself, and the strip says so until it is
  /// sent or cleared. Anything typed then waits with it.
  var moved = false
  /// The sends that may not have reached the Mac, oldest first.
  private(set) var attempts: [Attempt] = []
  // What the strip sent, with when, as long as a pause could still make it uncertain.
  private var sent: [(attempt: Attempt, at: Duration)] = []

  /// Whether committed text waits instead of going.
  var holds: Bool {
    stops || moved || line
  }

  /// Whether nothing typed goes now, as the picture is paused or the person dictates: what is typed into a password
  /// field, which never waits, goes nowhere then. Once only the place moved, it goes as typed.
  var stops: Bool {
    paused || dictating
  }

  /// What the strip says under its text, if anything.
  var note: Note? {
    paused ? .paused : moved ? .moved : nil
  }

  /// The strip sent `text`, at `time`, with Return after it or not.
  mutating func sent(_ text: String, returned: Bool, at time: Duration) {
    sent = sent.filter { time - $0.at <= Self.late } + [(Attempt(text: text, returned: returned), time)]
  }

  /// The visit was seen to pause at `time`: what the strip sent within ``late`` before becomes uncertain, each send
  /// apart, in order. Nothing goes again.
  mutating func pause(at time: Duration) {
    paused = true
    attempts += sent.filter { time - $0.at <= Self.late }
      .map(\.attempt)
    sent = []
  }

  /// The picture is back: Send works again, and nothing goes by itself.
  mutating func resume() {
    paused = false
  }

  /// The strip was cleared: its note goes with its text. The uncertain sends stay, each for its own choice.
  mutating func cleared() {
    moved = false
  }

  /// An uncertain send is let go, as the person discarded it or took its text to edit.
  ///
  /// - Parameter index: Which, oldest first.
  /// - Returns: It; nil for none there.
  @discardableResult
  mutating func dropAttempt(_ index: Int) -> Attempt? {
    attempts.indices.contains(index) ? attempts.remove(at: index) : nil
  }
}
