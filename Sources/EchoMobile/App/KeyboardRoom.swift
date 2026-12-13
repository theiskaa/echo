import CoreGraphics

/// How far up the window's foot a keyboard reaches, counted only for Echo's own. iPadOS tells every app in sight of a
/// keyboard that it came up, whoever's it is: one brought up in an app beside Echo, as when the person types in another
/// window with the on-screen keyboard, leaves Echo's room as it was, so nothing of Echo's moves for it. A docked
/// keyboard, or the bar a hardware keyboard leaves, stands on the screen's foot, across the whole screen or in its
/// corner, so it is wider or narrower than a window beside another app or one that runs off the screen's side, and
/// covers the window's foot where it stands over it. A floating or undocked keyboard doesn't reach the screen's foot
/// and covers none of its foot; where it stands over the window is told apart
/// (``floating(keyboard:isLocal:window:screen:)``), so the caret can be kept clear of it. Pure, so it is tested without
/// a keyboard.
nonisolated enum KeyboardRoom {
  /// How far up the window's foot the keyboard reaches.
  ///
  /// - Parameters:
  ///   - keyboard: The keyboard's frame as it ends, in the window's coordinates.
  ///   - isLocal: Whether it is this app's, as `UIResponder.keyboardIsLocalUserInfoKey` says.
  ///   - window: The window's bounds.
  ///   - screen: The screen's bounds, in the window's coordinates.
  /// - Returns: How far, in points; zero for another app's keyboard, one off the screen's foot or beside the window, or
  ///   one gone down.
  static func height(keyboard: CGRect, isLocal: Bool, window: CGRect, screen: CGRect) -> CGFloat {
    guard isLocal, !keyboard.isEmpty, keyboard.maxY >= screen.maxY, keyboard.minX < window.maxX,
      keyboard.maxX > window.minX
    else {
      return .zero
    }
    return min(max(.zero, window.maxY - keyboard.minY), window.height)
  }

  /// Where Echo's own keyboard floats over the window, undocked or floating, clear of the screen's foot.
  ///
  /// - Parameters:
  ///   - keyboard: The keyboard's frame as it ends, in the window's coordinates.
  ///   - isLocal: Whether it is this app's, as `UIResponder.keyboardIsLocalUserInfoKey` says.
  ///   - window: The window's bounds.
  ///   - screen: The screen's bounds, in the window's coordinates.
  /// - Returns: The part of the window it covers; nil for another app's keyboard, one docked at the screen's foot, one
  ///   beside the window, or one gone down.
  static func floating(keyboard: CGRect, isLocal: Bool, window: CGRect, screen: CGRect) -> CGRect? {
    let over = keyboard.intersection(window)
    guard isLocal, !keyboard.isEmpty, keyboard.maxY < screen.maxY, !over.isEmpty else {
      return nil
    }
    return over
  }
}
