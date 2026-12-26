import SwiftUI

/// A problem's row coming and going (``SwiftUI/View/problemTransition()``).
struct ProblemTransition: ViewModifier {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .transition(
        AsymmetricTransition(
          insertion: OpacityTransition()
            .animation(reduceMotion ? Motion.reduced : Motion.strong(Motion.crossFade)),
          removal: OpacityTransition()
        )
      )
  }
}
