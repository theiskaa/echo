import SwiftUI

/// A row coming in from a little above or below as it fades in, and going the same way; with no travel it only fades.
struct RowEntrance: Transition {
  /// How far down from its place it comes from, above it where negative; zero with Reduce Motion.
  let travel: CGFloat

  func body(content: Content, phase: TransitionPhase) -> some View {
    content
      .opacity(phase.isIdentity ? 1 : 0)
      .offset(y: phase.isIdentity ? 0 : travel)
  }
}
