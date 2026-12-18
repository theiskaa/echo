import SwiftUI

extension EnvironmentValues {
  /// How far up the window's foot Echo's own keyboard reaches, in points: zero while it is down, and for another app's
  /// keyboard, which iPadOS tells every app in sight of. The app's root reads it from the scene. The keys row stands on
  /// top of it (``MobileMainView``).
  @Entry public var keyboardRoom: CGFloat = 0
}
