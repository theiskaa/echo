import Foundation

/// How a launch gives way to the copies of Echo already running: to the first of them to have started, which it gives a
/// while to end, as one on its way out still counts as running. It then looks again, and starts when none is left, so
/// this Mac is never without Echo because two copies went at once.
nonisolated struct GivingWay: Equatable, Sendable {
  /// What this copy does next.
  enum Step: Equatable, Sendable {
    /// It starts: no copy is left to give way to.
    case start
    /// It gives way: it looks again once that copy has ended, or after a while.
    case wait
    /// It quits: another copy stays.
    case quit
  }

  // The copy it gave way to last.
  private var last: pid_t?

  /// What this copy does, given the copies running now.
  ///
  /// - Parameters:
  ///   - first: The first to have started of those that started before this one; nil when none is left.
  ///   - besideAnother: Whether one that started after it runs, asked once the copies it gave way to have gone. The new
  ///     copy an update opened stays in their place, and looks for no other; any other starts as this one goes.
  /// - Returns: The next step.
  mutating func look(_ first: pid_t?, besideAnother: () -> Bool) -> Step {
    if let last, last == first || (first == nil && besideAnother()) {
      return .quit
    }
    last = first
    return first == nil ? .start : .wait
  }
}
