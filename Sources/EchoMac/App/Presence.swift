import Observation

/// Whether the person is at this Mac: not when its screen is locked, it sleeps, or another account is in front, which
/// it tells apart, as this Mac is shared only from the account in front.
/// Observable, so work that must wait for them, as an update reopening Echo, waits on it.
@Observable
final class Presence {
  /// Whether the person is away now.
  private(set) var isAway: Bool
  /// Called on the main thread as the person goes away, so what plays for them stops.
  @ObservationIgnored private(set) var wentAway: () -> Void = {}
  /// Whether another account is in front of this one now.
  private(set) var isBehind: Bool
  /// Called on the main thread with whether another account is in front, each time that changes.
  @ObservationIgnored private(set) var accountMoved: (_ isBehind: Bool) -> Void = { _ in }
  @ObservationIgnored private var watch: AwayWatch?

  /// Starts following the person's presence: from how this Mac stands, then by the notices macOS posts.
  ///
  /// - Parameter now: How this Mac stands as watching begins.
  init(from now: Away) {
    isAway = now.isAway
    isBehind = now.isBehind
    let watch = AwayWatch { [weak self] in
      guard let self else {
        return
      }
      noticed(away: watch?.isAway ?? false, behind: watch?.isBehind ?? false)
    }
    watch.start(from: now)
    self.watch = watch
  }

  /// Takes in how this Mac stands after a notice, and tells of what changed. Internal, so tests can say it.
  ///
  /// - Parameters:
  ///   - away: Whether the person is away.
  ///   - behind: Whether another account is in front.
  func noticed(away: Bool, behind: Bool) {
    let (left, moved) = (away && !isAway, behind != isBehind)
    isAway = away
    isBehind = behind
    if left {
      wentAway()
    }
    if moved {
      accountMoved(behind)
    }
  }

  /// Shares this Mac only while this account is in front (``EchoController/accountMoved(behind:)``).
  ///
  /// - Parameter echo: The app's state, whose sharing stops and comes back.
  func sharesInFront(_ echo: EchoController) {
    accountMoved = { echo.accountMoved(behind: $0) }
  }

  /// Mutes the other Mac's sound each time the person goes away: locked, asleep or another user in front. Only a press
  /// of its speaker brings it back.
  ///
  /// - Parameter echo: The app's state, whose visit is muted.
  func mutesVisit(of echo: EchoController) {
    wentAway = { echo.viewer?.visit.muteSound() }
  }
}
