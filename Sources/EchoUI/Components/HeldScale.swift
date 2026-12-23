import SwiftUI

/// Makes a button a little smaller as it is pressed, and lets it back as it is let go: by as much as the page it is on
/// says (``SwiftUICore/EnvironmentValues/heldScale``), so a button elsewhere stays as large as it is.
struct HeldScale: ViewModifier {
  let isHeld: Bool
  @Environment(\.heldScale) private var scale

  func body(content: Content) -> some View {
    content
      .animation(Motion.introductionPress) { button in
        button.scaleEffect(isHeld ? scale : 1)
      }
  }
}
