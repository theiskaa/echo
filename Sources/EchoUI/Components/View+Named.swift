import SwiftUI

extension View {
  /// Names what shows a symbol alone, or words cut short, for the pointer's help and for VoiceOver.
  ///
  /// SwiftUI hands help on as VoiceOver's hint, which would say the name again after a pause; an empty hint takes that
  /// away.
  ///
  /// - Parameter name: Its name.
  /// - Returns: The view, named.
  func named(_ name: String) -> some View {
    help(name)
      .accessibilityLabel(name)
      .accessibilityHint("")
  }
}
