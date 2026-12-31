import SwiftUI

extension EnvironmentValues {
  /// How large a key's face is drawn, of its size at the person's text size: less where a fold down through the keys
  /// row holds its keys shorter (``KeyRowFit/mostKey(_:width:cards:clear:)``).
  @Entry var keyFaceScale: CGFloat = 1
}
