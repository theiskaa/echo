/// How long the shared Mac takes to answer what the stage asks of the display, measured on the link in use: from a
/// viewport told to the first picture of the generation it starts. What it learns says how far ahead a moving view or
/// a slow pinch must ask, so the part asked is there as the view gets to it. Pure.
package struct AskTime: Equatable, Sendable {
  /// What it believes before anything was measured: a new part's first picture came 92 to 116 ms after its ask through
  /// a modelled 800 KB/s link, real encoder and decoder, so a little above that.
  package static let first = Duration.milliseconds(120)
  // How much of each answer measured goes into what it believes: a quarter, so one late answer moves it a little.
  private static let weight = 0.25
  // An answer slower than this was no answer to the ask, as one held while the room changed: a whole second.
  private static let longest = Duration.seconds(1)

  /// How long an answer takes, as it believes now.
  package private(set) var answer = AskTime.first
  // When the ask waiting for its answer was told; nil while none waits.
  private var asked: Duration?

  /// Creates it before anything was measured.
  package init() {}

  /// A viewport was told at `now`: the next first picture answers it. A later ask before that answer counts from its
  /// own time, as the Mac starts only the newest.
  ///
  /// - Parameter now: When, on a clock that never jumps.
  package mutating func asked(at now: Duration) {
    asked = now
  }

  /// The first picture of a new generation was drawn at `now`, answering the ask waiting, if one is.
  ///
  /// - Parameter now: When, on the same clock.
  package mutating func answered(at now: Duration) {
    guard let asked else {
      return
    }
    self.asked = nil
    let took = now - asked
    guard took >= .zero, took <= Self.longest else {
      return
    }
    answer = answer * (1 - Self.weight) + took * Self.weight
  }
}
