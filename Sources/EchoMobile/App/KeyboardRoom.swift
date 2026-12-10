import CoreGraphics

/// How far up the window's foot a keyboard reaches, counted only for Echo's own. iPadOS tells every app in sight of a
/// keyboard that it came up, whoever's it is: one brought up in an app beside Echo, as when the person types in another
/// window with the on-screen keyboard, leaves Echo's room as it was, so nothing of Echo's moves for it. A keyboard that
/// doesn't reach the window's foot, floating or undocked, covers none of it. Pure, so it is tested without a keyboard.
nonisolated enum KeyboardRoom {
  /// How far up the window's foot the keyboard reaches.
  ///
  /// - Parameters:
  ///   - keyboard: The keyboard's frame as it ends, in the window's coordinates.
  ///   - isLocal: Whether it is this app's, as `UIResponder.keyboardIsLocalUserInfoKey` says.
  ///   - window: The window's bounds.
  /// - Returns: How far, in points; zero for another app's keyboard, one that doesn't reach the window's foot, or one
  ///   gone down.
  static func height(keyboard: CGRect, isLocal: Bool, window: CGRect) -> CGFloat {
    guard isLocal, !keyboard.isEmpty, keyboard.maxY >= window.maxY, keyboard.minX <= window.minX,
      keyboard.maxX >= window.maxX
    else {
      return .zero
    }
    return min(max(.zero, window.maxY - keyboard.minY), window.height)
  }
}
