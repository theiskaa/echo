import SwiftUI

/// The small shake of what can move while something is dragged, as the Home Screen's apps shake: each swings a little
/// to either side for as long as it is on, neighbours out of step. With Reduce Motion it stays still.
struct Jiggle: ViewModifier {
  let isOn: Bool
  // Which side it swings to first, and how long a swing takes it, its own, so neighbours are out of step.
  @State private var first = Bool.random() ? 1.0 : -1
  @State private var swing = Double.random(in: Motion.jiggleSwing)
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .phaseAnimator(sides) { content, side in
        content
          .rotationEffect(Motion.jiggle * side)
      } animation: { _ in
        .easeInOut(duration: swing)
      }
  }

  // The sides it swings between; one, upright, while it is still, which runs no animation.
  private var sides: [Double] {
    isOn && !reduceMotion ? [first, -first] : [0]
  }
}

#if DEBUG
  #Preview("Four keys shaking") {
    HStack(spacing: KeyRowLayout.editorGap) {
      ForEach(PreviewStates.keyRowEditor.parts.flatMap(\.rows).prefix(4)) { row in
        KeyTile(cap: row.cap)
          .modifier(Jiggle(isOn: true))
      }
    }
    .padding()
    .background(Colors.listCard)
  }
#endif
