import SwiftUI

extension EnvironmentValues {
  /// Whether the page hides the status bar, as a visit's does (``StatusBarRule``), which a sheet over it then keeps
  /// hidden (``StatusBarAsUnder``).
  @Entry var hidesStatusBar = false
}
