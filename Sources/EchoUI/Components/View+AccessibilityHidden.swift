import SwiftUI

extension View {
  /// Hides the view, with all that is in it, from VoiceOver for as long as `hides` holds, and otherwise says nothing.
  ///
  /// Not `accessibilityHidden(hides)`: once that says no, VoiceOver also reads what the views inside hide themselves,
  /// their drawings and all, measured on macOS 27 and iOS 27.
  ///
  /// - Parameter hides: Whether the view is hidden now.
  /// - Returns: The view, hidden from VoiceOver while `hides` holds.
  func accessibilityHidden(while hides: Bool) -> some View {
    accessibilityHidden(true, isEnabled: hides)
  }
}
