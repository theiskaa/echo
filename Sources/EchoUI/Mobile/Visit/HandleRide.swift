import SwiftUI

/// Moves the handle at a side of full screen with what it brings (``FullScreenSlide``): as far in from the edge as
/// that has come, faded by then (``FullScreenLayout/handleInk(come:)``), under a finger and on the same springs once it
/// lifts. With Reduce Motion it only fades, but under a finger, whose own move it is.
struct HandleRide: ViewModifier {
  let side: StageStand.Side
  /// Whether what it brings stands in its place.
  let isOut: Bool
  /// How far what it brings goes to be out of sight.
  let travel: CGFloat
  @Environment(\.fullScreenPull) private var pull
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    let isPulled = pull?.side == side
    let stand = FullScreenSlide.Stand(isOut: isOut, isPulled: isPulled)
    return
      content
      .modifier(Step(animatableData: come(isPulled), way: reduceMotion && !isPulled ? .zero : side.inward * travel))
      .transaction(value: stand) { stand.moves(&$0, reduceMotion: reduceMotion) }
  }

  // The share of its way the side has come.
  private func come(_ isPulled: Bool) -> CGFloat {
    guard isPulled, let pull, travel > .zero else {
      return isOut ? 1 : .zero
    }
    return 1 - FullScreenLayout.away(inward: pull.inward, isOut: isOut, travel: travel) / travel
  }

  // The handle part of the way in, its ink read at each step.
  private struct Step: ViewModifier, Animatable {
    var animatableData: CGFloat
    let way: CGFloat

    func body(content: Content) -> some View {
      content
        .opacity(FullScreenLayout.handleInk(come: animatableData))
        .offset(x: way * animatableData)
    }
  }
}

#if DEBUG
  #Preview("At the edge, light and dark") {
    LightAndDark {
      FullScreenHandle(side: .leading, name: "Keys", isOut: false, travel: PreviewStates.phoneWidth) {}
        .padding()
        .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
