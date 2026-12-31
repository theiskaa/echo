import SwiftUI

/// The arrows' dial above their joystick while a finger holds it: the joystick on round glass, a little larger than the
/// key and right over it, clear of the thumb (``KeyRowLayout/dialLift``), so the way the finger goes and the arrow
/// going are seen. It grows out of the key as the finger lands and goes back into it as the finger lifts; under Reduce
/// Motion it only fades.
struct ArrowDial: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// How many arrows have gone, each repeat counted.
  let count: Int
  /// The knob's lean, as the finger has it on the key; nil while none holds it.
  var knob: CGSize?
  /// Whether the finger lifted and it goes, its knob springing back to the middle meanwhile.
  var leaves = false
  /// Its width and height.
  let side: CGFloat
  /// The point of the dial nearest the key, which it grows out of as it comes up.
  var from: UnitPoint = .bottom
  // Whether it has come up.
  @State private var shown = false
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ArrowJoystick(lit: lit, count: count, knob: knob)
      .frame(width: side, height: side)
      .glassCardApart(radius: side / 2)
      .scaleEffect(isUp || reduceMotion ? 1 : Motion.dialFrom, anchor: from)
      .opacity(isUp ? 1 : 0)
      .animation(leaves ? Motion.dialLeave : Motion.dialIn, value: leaves)
      .onAppear {
        withAnimation(Motion.dialIn) {
          shown = true
        }
      }
  }

  private var isUp: Bool {
    shown && !leaves
  }
}

#if DEBUG
  #Preview("At rest, and with the up arrow going, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([nil, PreviewStates.keyRowLitBeat.lit], id: \.self) { lit in
          ArrowDial(lit: lit, count: 1, side: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale)
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
