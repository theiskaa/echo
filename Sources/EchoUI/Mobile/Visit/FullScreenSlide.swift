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
    ZStack {
      if shows {
        content
          .modifier(Following(pull: isPulled ? pull : nil, isOut: isOut, travel: travel, outward: outward))
          .transition(leaves)
      }
    }
    .onChange(of: travel, initial: true) { _, travel in
      pull?.travel[side] = travel
    }
    .transaction(value: Stand(isOut: isOut, isPulled: isPulled)) { change in
      change.animation = isPulled ? nil : change.animation ?? motion
    }
  }

  // The way out past the glass's edge.
  private var outward: CGFloat {
    switch side {
    case .leading: -1
    case .trailing: 1
    }
  }

  private var leaves: Leaving {
    Leaving(by: reduceMotion ? .zero : outward * travel)
  }

  private var motion: Animation {
    reduceMotion ? Motion.reduced : isOut ? Motion.sideIn : Motion.sideOut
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

  // What its moves start from.
  private struct Stand: Equatable {
    let isOut: Bool
    let isPulled: Bool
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
