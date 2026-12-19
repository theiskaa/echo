import EchoWire

/// The key that, held alone on a keyboard, makes a trackpad's two-finger swipe one of the Mac trackpad's three-finger
/// swipes, which iPadOS keeps for itself (``TrackpadScroll``), as Settings' Keyboard says: ⌃ unless the person chose
/// ⌥, or Off, which leaves every scroll a scroll. Its raw values are what the device keeps.
nonisolated enum SwipeKey: String, CaseIterable, Sendable {
  /// ⌃, the Mac's own key for Mission Control and the desktops.
  case control
  /// ⌥.
  case option
  /// None: a scroll with a key held goes to the Mac as it is.
  case off

  /// The modifier that swipes; nil for Off.
  var modifier: Modifiers? {
    switch self {
    case .control: .control
    case .option: .option
    case .off: nil
    }
  }

  /// The key's symbol, as the keyboard shows it; nil for Off.
  var symbol: String? {
    switch self {
    case .control: "⌃"
    case .option: "⌥"
    case .off: nil
    }
  }
}
