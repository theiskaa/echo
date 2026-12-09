/// The line that shows on coming back after ⌘Tab or ⌘Space went to the iPad, not the Mac, saying how to send them
/// there. Neither press reaches Echo, so the hint reads ⌘'s own press against the moment the scene resigned active,
/// both on the presses' clock: on ⌘Tab, ⌘'s up came 12 ms before the resign; on ⌘H, which also leaves the app, the
/// press was cancelled 16 ms after it; on ⌘Space, ⌘ was still held 0.6 s after it.
nonisolated enum SwitchHint: Equatable {
  /// ⌘Tab, or ⌘H, went to the iPad: ⌥Tab switches the Mac's apps.
  case appSwitcher
  /// ⌘Space went to the iPad: ⌥Space opens the Mac's Spotlight.
  case spotlight

  // How far either side of the resign ⌘'s press counts, from one run of each on an iPad Air with iPadOS 26.5: more runs
  // may widen it, but it stays far below ⌘Space's 0.6 s.
  static let window = Duration.milliseconds(50)
  // How many times the hint shows, ever: enough to learn it, not enough to be in the way.
  static let most = 2

  /// The line to show, if any: ⌘ alone, held at some moment in the window before the resign, then let go or
  /// cancelled no later than the window after it, is the app switcher; ⌘ alone still held after that is Spotlight.
  /// ⌘ let go earlier, or held with another key that reached Echo, isn't a switch.
  ///
  /// - Parameters:
  ///   - commandDown: When ⌘ went down.
  ///   - commandUp: When it came up or was cancelled; nil while it is held.
  ///   - resigned: When the scene resigned active.
  ///   - otherKey: Whether another key went down while ⌘ was held.
  ///   - shown: How many times the hint has shown before.
  /// - Returns: The line, or nil for none.
  static func after(
    commandDown: Duration,
    commandUp: Duration?,
    resigned: Duration,
    otherKey: Bool,
    shown: Int
  ) -> SwitchHint? {
    guard shown < most, !otherKey, commandDown <= resigned else {
      return nil
    }
    guard let commandUp else {
      return .spotlight
    }
    if commandUp < resigned - window {
      return nil
    }
    return commandUp <= resigned + window ? .appSwitcher : .spotlight
  }
}
