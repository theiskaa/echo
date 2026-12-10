import SwiftUI

/// The system's paste button on the keys row as near the keys beside it as the system lets it look: its glyph alone, on
/// a grey close to the row's glass, as the system draws the button solid; or, off, the system's own tinted button.
struct PasteLikeKeys: ViewModifier {
  /// Whether it looks like the keys.
  let isOn: Bool

  func body(content: Content) -> some View {
    if isOn {
      content
        .tint(Palette.pasteKey)
    } else {
      content
    }
  }
}
