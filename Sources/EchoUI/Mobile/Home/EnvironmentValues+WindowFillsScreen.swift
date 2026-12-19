import SwiftUI

extension EnvironmentValues {
  /// Whether the window fills its screen, which the app's root reads from the scene and says again whenever the
  /// window's room changes. While it does, a visit's picture hides the home indicator, and the status bar where the
  /// window's top keeps its room anyway (``StatusBarRule``).
  @Entry public var windowFillsScreen = false
}
