import EchoHost
import EchoUI

/// When the banner comes up: once for each session and each change in it, and again once this Mac's person is back if
/// they may have missed it: this Mac was locked since, or it came up while another account was in front. Pure.
struct BannerShowing {
  /// What the banner came up with last, up still or faded since; nil while no Mac is connected, or while it has still
  /// to come up.
  private(set) var shown: BannerState?
  // Whether the person here may have missed what came up last.
  private var isMissed = false

  /// Takes in how things stand now.
  ///
  /// - Parameters:
  ///   - state: What the banner says, or nil while no Mac is connected.
  ///   - lock: How this Mac's screen stands.
  /// - Returns: Whether the banner comes up with it.
  mutating func comesUp(_ state: BannerState?, lock: ScreenLock) -> Bool {
    if isMissed, lock == .unlocked {
      shown = nil
    }
    let comesUp = state != nil && state != shown
    shown = state
    switch lock {
    case .unlocked:
      isMissed = false
    case .locked:
      isMissed = true
    case .away:
      isMissed = isMissed || comesUp
    }
    return comesUp
  }

  /// There was no screen for the banner to come up on, so it has still to come up.
  mutating func hadNoScreen() {
    shown = nil
  }
}
