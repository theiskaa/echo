import SwiftUI

/// The small shake of what can move while something is dragged, as the Home Screen's apps shake: each swings a little
/// to either side for as long as the finger holds what it drags, neighbours out of step, easing into it and back to
/// rest. With Reduce Motion it stays still.
struct Jiggle: ViewModifier {
  let isOn: Bool
  /// Whether the finger holds what is dragged. A binding, so that as it lets go only this is drawn again.
  @Binding var isHeld: Bool
  // Which side it leans to first, and how long a swing takes it, its own, so neighbours are out of step.
  @State private var lean: Double = Bool.random() ? 1 : -1
  @State private var swing = Double.random(in: Motion.jiggleSwing)
  // An animation runs from one look to another, so what first appears in the middle of a drag appears upright.
  @State private var hasAppeared = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  // It leans to one side, and from there swings to the other and back.
  func body(content: Content) -> some View {
    content
      .animation(Motion.jiggleRest) {
        $0.rotationEffect(shakes ? Motion.jiggle * -lean : .zero)
      }
      .animation(shakes ? toAndFro : Motion.jiggleRest) {
        $0.rotationEffect(shakes ? Motion.jiggle * lean * 2 : .zero)
      }
      .onAppear { hasAppeared = true }
  }

  private var shakes: Bool {
    isOn && isHeld && hasAppeared && !reduceMotion
  }

  private var toAndFro: Animation {
    .easeInOut(duration: swing)
      .repeatForever()
  }
}

#if DEBUG
  #Preview("The middle's keys shaking") {
    HStack(spacing: KeyRowLayout.editorGap) {
      ForEach(PreviewStates.keyRowEditor.parts[1].rows) { row in
        KeyTile(cap: row.cap)
          .modifier(Jiggle(isOn: true, isHeld: .constant(true)))
      }
    }
    .padding()
    .background(Colors.listCard)
  }
#endif
