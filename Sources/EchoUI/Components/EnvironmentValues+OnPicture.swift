import SwiftUI

extension EnvironmentValues {
  /// Whether the keys and what stands with them lie on the Mac's picture, which shows through their glass: they have a
  /// ground on it (``FullScreenGround``), and a quiet key keeps more of its ink (``KeyRowLayout/quiet(onPicture:)``).
  @Entry var onPicture = false
}
