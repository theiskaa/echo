import SwiftUI

extension View {
  /// The button in its group's look: macOS's own push button in the Mac's Settings, Echo's small capsule elsewhere.
  ///
  /// - Parameter kind: The capsule it is elsewhere, which also says whether it is the one thing to do.
  /// - Returns: The button.
  func formButton(_ kind: CapsuleButtonStyle.Kind) -> some View {
    modifier(FormButton(kind: kind))
  }
}
