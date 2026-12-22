import Foundation

/// How a launch gives way to the copies of Echo already running: to the first of them to have started, which it gives a
/// while to end, as one on its way out still counts as running. It then looks again, and starts when none is left, so
/// this Mac is never without Echo because two copies went at once.
nonisolated struct GivingWay: Equatable, Sendable {
  /// A copy that started before this one and still runs.
  struct Earlier: Equatable, Sendable {
    /// Its process.
    let pid: pid_t
    /// The app it runs from, when an update of that is unfinished: one it installs now, or one left so that couldn't
    /// be undone.
    let unfinished: URL?
  }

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
  private var last: Earlier?

  /// What this copy does, given the copies running now.
  ///
  /// - Parameters:
  ///   - first: The first to have started of those that started before this one; nil when none is left.
  ///   - isUnfinished: Whether an update of an app is unfinished now. The copy that installs one finishes it as its
  ///     last step, and the new copy it opened stays in its place, and looks for no other.
  /// - Returns: The next step.
  mutating func look(_ first: Earlier?, isUnfinished: (URL) -> Bool) -> Step {
    if let last, last.pid == first?.pid || last.unfinished.map(isUnfinished) == false {
      return .quit
    }
    last = first
    return first == nil ? .start : .wait
  }
}
