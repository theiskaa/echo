import SwiftUI

/// What fades in once its place is free, and fades out sooner. Come back to before it has gone, it waits as it does
/// when it is new, so what took its place meanwhile has left it.
struct IntroductionFading: Transition {
  /// How it fades in, and how it fades out.
  let comes: Animation
  let goes: Animation

  func body(content: Content, phase: TransitionPhase) -> some View {
    content.animation(phase.isIdentity ? comes : goes) { faded in
      faded.opacity(phase.isIdentity ? 1 : 0)
    }
  }
}
