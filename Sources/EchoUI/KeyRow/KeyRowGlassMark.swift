import SwiftUI

/// Names a card's glass in the keys row's namespace, where there is one (``EnvironmentValues/keyRowGlass``), so it
/// morphs to and from the glass that shares its name as the person takes control or gives it back.
struct KeyRowGlassMark: ViewModifier {
  /// Which card it is.
  let id: KeyRowGlassID
  @Environment(\.keyRowGlass) private var glass

  func body(content: Content) -> some View {
    if let glass {
      content
        .glassEffectID(id, in: glass)
    } else {
      content
    }
  }
}
