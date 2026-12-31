import SwiftUI

/// Moves one side of full screen with the finger that slides it (``FullScreenPull``), and once it lifts, to its place
/// or past the glass's edge. It shows while it stands there or a finger has it. With Reduce Motion it fades in and out
/// where it stands, but under a finger, whose own move it is.
struct FullScreenSlide: ViewModifier {
  let side: StageStand.Side
  /// Whether it stands in its place.
  let isOut: Bool
  /// How far it goes to be out of sight.
  let travel: CGFloat
  @Environment(\.fullScreenPull) private var pull
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    let isPulled = pull?.side == side
    let shows = isOut || isPulled
    let stand = Stand(isOut: isOut, isPulled: isPulled)
    return ZStack {
      if shows {
        content
          .modifier(Following(pull: isPulled ? pull : nil, isOut: isOut, travel: travel, outward: -side.inward))
          .transition(leaves)
      }
    }
    .onChange(of: travel, initial: true) { _, travel in
      pull?.travel[side] = travel
    }
    .transaction(value: stand) { stand.moves(&$0, reduceMotion: reduceMotion) }
  }

  private var leaves: Leaving {
    Leaving(by: reduceMotion ? .zero : -side.inward * travel)
  }

  /// What the moves of a side, and of its handle with it, start from.
  struct Stand: Equatable {
    /// Whether the side stands in its place.
    let isOut: Bool
    /// Whether a finger has it.
    let isPulled: Bool

    /// Has it go to its place or out of sight on the change's own curve, else a side's; at once under a finger.
    ///
    /// - Parameters:
    ///   - change: The change.
    ///   - reduceMotion: Whether Reduce Motion is on.
    func moves(_ change: inout Transaction, reduceMotion: Bool) {
      let own = reduceMotion ? Motion.reduced : isOut ? Motion.sideIn : Motion.sideOut
      change.animation = isPulled ? nil : change.animation ?? own
    }
  }

  // Out past the glass's edge, or where that is no way at all, a fade in its place.
  private struct Leaving: Transition {
    let by: CGFloat

    func body(content: Content, phase: TransitionPhase) -> some View {
      content
        .opacity(phase.isIdentity || by != .zero ? 1 : 0)
        .offset(x: phase.isIdentity ? .zero : by)
    }
  }

  // The side as far out as the finger has it: apart, so the finger's moves draw nothing but its place.
  private struct Following: ViewModifier {
    let pull: FullScreenPull?
    let isOut: Bool
    let travel: CGFloat
    let outward: CGFloat

    func body(content: Content) -> some View {
      content.offset(x: outward * away)
    }

    private var away: CGFloat {
      pull.map { FullScreenLayout.away(inward: $0.inward, isOut: isOut, travel: travel) } ?? .zero
    }
  }
}
