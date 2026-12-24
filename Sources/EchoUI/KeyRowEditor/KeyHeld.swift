import SwiftUI

/// Leaves the place of a key looking empty while the finger holds it, before iOS 27, whose own reordering does so
/// itself. Let go, the key is back in sight where it then stands, and never slides there beside the one the finger
/// held, so this goes round all that moves its tile.
struct KeyHeld: ViewModifier {
  /// Whether it is the one held. What lists the keys says so, and no longer reaches a tile that is leaving, whose place
  /// so stays empty.
  let isHeld: Bool

  func body(content: Content) -> some View {
    if #available(iOS 27.0, macOS 27.0, *) {
      content
    } else {
      content
        .opacity(isHeld ? 0 : 1)
        .transaction { $0.animation = isHeld ? nil : $0.animation }
    }
  }
}
