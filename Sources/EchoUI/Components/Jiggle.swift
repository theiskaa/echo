import SwiftUI

/// The small shake of what can move while something is dragged, as the Home Screen's apps shake: each swings a little
/// to either side for as long as it is on, neighbours out of step, easing into it and back to rest. With Reduce Motion
/// it stays still.
struct Jiggle: ViewModifier {
  let isOn: Bool
  // Where it is in its swing: 1 at one side, -1 at the other and 0 upright; and whether it goes on swinging.
  @State private var side = 0.0
  @State private var swings = false
  // Which side it swings to first, and how long a swing takes it, its own, so neighbours are out of step.
  @State private var first: Double = Bool.random() ? 1 : -1
  @State private var swing = Double.random(in: Motion.jiggleSwing)
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .rotationEffect(Motion.jiggle * side)
      .onChange(of: isOn && !reduceMotion, initial: true) { _, isOn in
        swings = isOn
        if isOn {
          start()
        } else {
          withAnimation(Motion.jiggleRest) { side = 0 }
        }
      }
  }

  // Half a swing from upright to its first side, then from side to side until it comes to rest.
  private func start() {
    withAnimation(.easeOut(duration: swing / 2)) {
      side = first
    } completion: {
      guard swings else {
        return
      }
      withAnimation(.easeInOut(duration: swing).repeatForever()) { side = -first }
    }
  }
}

#if DEBUG
  #Preview("The middle's keys shaking") {
    HStack(spacing: KeyRowLayout.editorGap) {
      ForEach(PreviewStates.keyRowEditor.parts[1].rows) { row in
        KeyTile(cap: row.cap)
          .modifier(Jiggle(isOn: true))
      }
    }
    .padding()
    .background(Colors.listCard)
  }
#endif
