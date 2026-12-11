/// The line that shows on coming back after ⌘Tab or ⌘Space went to this device, not the Mac, saying how to send them
/// there. Neither press reaches Echo, so the hint reads ⌘'s own press against the moment the scene resigned active,
/// both on the presses' clock: on ⌘Tab, ⌘'s up came 12 ms before the resign; on ⌘H, which also leaves the app, the
/// press was cancelled 16 ms after it; on ⌘Space, ⌘ was still held 0.6 s after it.
nonisolated enum SwitchHint: Equatable {
  /// ⌘Tab, or ⌘H, went to this device: ⌥Tab switches the Mac's apps.
  case appSwitcher
  /// ⌘Space went to this device: ⌥Space opens the Mac's Spotlight.
  case spotlight

  // How far either side of the resign ⌘'s press counts, from one run of each on an iPad Air with iPadOS 26.5: more runs
  // may widen it, but it stays far below ⌘Space's 0.6 s.
  private static let window = Duration.milliseconds(50)
  // How many times the hint shows, ever: enough to learn it, not enough to be in the way.
  private static let most = 2

  /// The line to show, if any: ⌘ alone, held at some moment in the window before the resign, then let go or
  /// cancelled no later than the window after it, is the app switcher; ⌘ alone still held after that is Spotlight.
  /// ⌘ let go earlier, or held with another key that reached Echo, isn't a switch.
  ///
  /// - Parameters:
  ///   - command: ⌘'s last press.
  ///   - resigned: When the scene resigned active.
  ///   - shown: How many times the hint has shown before.
  /// - Returns: The line, or nil for none.
  static func after(_ command: CommandPress, resigned: Duration, shown: Int) -> SwitchHint? {
    guard shown < most, !command.otherKey, command.down <= resigned else {
      return nil
    }
    guard let up = command.up else {
      return .spotlight
    }
    if up < resigned - window {
      return nil
    }
    return up <= resigned + window ? .appSwitcher : .spotlight
  }
}
