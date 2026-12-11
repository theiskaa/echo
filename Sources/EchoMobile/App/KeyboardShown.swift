import CoreGraphics

/// Whether a keyboard Echo brought up says a hardware keyboard is attached. With one attached, iPadOS brings up only
/// its bar of shortcuts and dictation, no taller than ``barMost``; with none, the letters keyboard, docked, floating
/// or split, is taller. So Echo learns of a keyboard GameController doesn't report, and of its going, on the next
/// keyboard it brings up. Another app's keyboard, one that ends off the screen, or none says nothing. Pure, so it is
/// tested without a keyboard.
nonisolated enum KeyboardShown {
  /// The tallest keyboard that is only the bar a hardware keyboard leaves, in points: above a bar with a row of
  /// Echo's own over it, below the shortest letters keyboard, a phone's held sideways.
  static let barMost: CGFloat = 120

  /// Whether the keyboard says a hardware keyboard is attached.
  ///
  /// - Parameters:
  ///   - keyboard: The keyboard's frame as it ends, on the screen.
  ///   - isLocal: Whether it is this app's, as `UIResponder.keyboardIsLocalUserInfoKey` says.
  ///   - screen: The screen's bounds.
  /// - Returns: True for the bar alone, false for a letters keyboard, nil when it says nothing.
  static func hardwareKeyboard(keyboard: CGRect, isLocal: Bool, screen: CGRect) -> Bool? {
    guard isLocal, !keyboard.isEmpty, keyboard.minY < screen.maxY else {
      return nil
    }
    return keyboard.height <= barMost
  }
}
