import SwiftUI

/// A page of a row turning to the next: the next slides in from the trailing side as the last slides out the leading
/// one, both fading. With Reduce Motion they only cross-fade.
struct PageTurn: Transition {
  /// Whether the pages slide, as without Reduce Motion.
  let slides: Bool

  func body(content: Content, phase: TransitionPhase) -> some View {
    content
      .opacity(phase.isIdentity ? 1 : 0)
      .visualEffect { [slides] effect, proxy in
        effect.offset(x: slides ? -phase.value * proxy.size.width : .zero)
      }
  }
}
