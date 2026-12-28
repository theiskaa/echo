import EchoHost
import EchoUI

/// When the banner comes up: once for each session and each change in it, and again once this Mac's person is back if
/// they may have missed it: this Mac was locked since, or it came up while another account was in front. Pure.
struct BannerShowing {
  /// What the banner came up with last, up still or faded since; nil while no Mac is connected, or while it has still
  /// to come up.
  private(set) var shown: BannerState?
  /// What VoiceOver says as the banner comes up: its lines that weren't up already. Nil for none, and while the person
  /// isn't at this Mac, as the banner comes up again once they are back.
  private(set) var said: String?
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
    let before = Self.lines(shown)
    let new = Self.lines(state)
      .filter { !before.contains($0) }
    said = lock == .unlocked && !new.isEmpty ? new.joined(separator: "\n") : nil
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

  private static func lines(_ state: BannerState?) -> [String] {
    [state?.title, state?.detail, state?.fix?.line, state?.ask?.line].compactMap(\.self)
  }
}
