import SwiftUI

/// Makes a button a little smaller as it is pressed, and lets it back as it is let go: by as much as the page it is on
/// says (``SwiftUICore/EnvironmentValues/heldScale``). With Reduce Motion it stays as large as it is.
struct HeldScale: ViewModifier {
  let isHeld: Bool
  @Environment(\.heldScale) private var scale
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .animation(Motion.press) { button in
        button.scaleEffect(isHeld && !reduceMotion ? scale : 1)
      }
  }
}
