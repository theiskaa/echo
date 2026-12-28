import SwiftUI

extension View {
  /// Names a row's control for VoiceOver by the row's words, its title and then the line under it, which the row itself
  /// then leaves out (``FormRow/spokenByControl()``). Voice Control still knows it by the title alone.
  ///
  /// - Parameters:
  ///   - title: The row's title.
  ///   - detail: The line under it; nil for none.
  /// - Returns: The control, named.
  func rowSpoken(_ title: String, detail: String?) -> some View {
    accessibilityLabel(detail.map { "\(title), \($0)" } ?? title)
      .accessibilityInputLabels([title])
  }
}
