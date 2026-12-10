import SwiftUI

extension View {
  /// Sets the system's paste button on the keys row as the keys beside it look (``PasteLikeKeys``).
  ///
  /// - Parameter isOn: Whether it looks like the keys, or the system's own button.
  /// - Returns: The button.
  func pasteLikeKeys(_ isOn: Bool) -> some View {
    modifier(PasteLikeKeys(isOn: isOn))
  }
}
