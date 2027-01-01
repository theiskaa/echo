import SwiftUI

/// Moves full screen's handle with the side it stands at (``FullScreenSlide``): as far in from the edge as that has
/// come, faded before that is in sight (``FullScreenLayout/handleInk(come:travel:)``), under a finger and on the same
/// springs once it lifts. With Reduce Motion it only fades, but under a finger, whose own move it is.
struct HandleRide: ViewModifier {
  let side: StageStand.Side
  /// Whether the sides stand in their places.
  let isOut: Bool
  /// How far a side goes to be out of sight.
  let travel: CGFloat
  @Environment(\.fullScreenPull) private var pull
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    let isPulled = pull?.side != nil
    let stand = FullScreenSlide.Stand(isOut: isOut, isPulled: isPulled)
    return
      content
      .modifier(Step(animatableData: come(isPulled), travel: travel, way: way(isPulled)))
      .transaction(value: stand) { stand.moves(&$0, reduceMotion: reduceMotion) }
  }

  // How far in it goes with the side.
  private func way(_ isPulled: Bool) -> CGFloat {
    reduceMotion && !isPulled ? .zero : side.inward * travel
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
    let travel: CGFloat
    let way: CGFloat

    func body(content: Content) -> some View {
      content
        .opacity(FullScreenLayout.handleInk(come: animatableData, travel: travel))
        .offset(x: way * animatableData)
    }
  }
}

#if DEBUG
  #Preview("At the edge, light and dark") {
    LightAndDark {
      FullScreenHandle(side: .leading, name: "Show Controls", isOut: false, travel: PreviewStates.phoneWidth) {}
        .padding()
        .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
