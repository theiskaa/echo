import EchoViewer
import Foundation

/// What a visit does as its scene comes back to the foreground: within the visit's own reconnect window it carries on,
/// so a person sees the same patience after switching apps as after a network drop; later it ends, so a window that
/// comes back hours on never starts a picture on the shared Mac without them. Times are on a clock that counts time
/// asleep, as an iPad left locked sleeps.
nonisolated struct ReturnRule {
  /// What to do with a visit that left.
  enum Step: Equatable {
    /// Carry on: reconnect, showing the last picture dimmed meanwhile.
    case resume
    /// End it: the Mac's page shows, with Open.
    case end
  }

  /// How long away a visit still carries on: as long as it reconnects after a drop.
  static let lasting = ReconnectRule.lasting
  /// How long the scene may stay in the foreground but inactive, under Control Center or an alert, before the visit
  /// leaves as it does in the background.
  static let inactiveLimit = Duration.seconds(60)

  /// When the visit left, if it has.
  private(set) var leftAt: ContinuousClock.Instant?

  /// The visit left: the scene went to the background, or stayed inactive for ``inactiveLimit``.
  ///
  /// - Parameter now: When.
  mutating func left(at now: ContinuousClock.Instant) {
    leftAt = leftAt ?? now
  }

  /// The scene is back in the foreground.
  ///
  /// - Parameter now: When.
  /// - Returns: What to do with the visit that left; nil when none did.
  mutating func back(at now: ContinuousClock.Instant) -> Step? {
    guard let leftAt else {
      return nil
    }
    self.leftAt = nil
    return Self.resumes(away: now - leftAt) ? .resume : .end
  }

  /// Whether a scene made again, after iOS ended Echo, dials the Mac it showed at once, as Open would: only when it
  /// left within ``lasting``, by the date it was kept with.
  ///
  /// - Parameters:
  ///   - leftAt: When the visit left, as kept.
  ///   - now: Now.
  /// - Returns: Whether to dial at once.
  static func dials(leftAt: Date, now: Date) -> Bool {
    resumes(away: .seconds(now.timeIntervalSince(leftAt)))
  }

  private static func resumes(away: Duration) -> Bool {
    away >= .zero && away <= lasting
  }
}
