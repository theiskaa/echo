import SwiftUI

/// One thing giving way to another where it stands, as Take Control to the keys at a side: the old fades out first and
/// the new comes in once it is gone (``PlaceFade``), so the two are never drawn through each other. With Reduce Motion
/// the caller gives no rise, and it is the same two fades.
struct PlaceSwap: Transition {
  /// How far from under its place the new comes; none and it only fades in.
  var rise: CGFloat = .zero

  func body(content: Content, phase: TransitionPhase) -> some View {
    content.modifier(PlaceFade(shows: phase.isIdentity, rise: rise))
  }
}

#if DEBUG
  #Preview("Two things in one place, one after the other") {
    @Previewable @State var second = false
    ZStack {
      if second {
        Text(PreviewStates.bringWord)
          .transition(PlaceSwap(rise: Motion.keysSwapRise))
      } else {
        Text(PreviewStates.stayWord)
          .transition(PlaceSwap())
      }
    }
    .onTapGesture { second.toggle() }
    .padding()
  }
#endif
