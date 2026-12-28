import SwiftUI

/// The lit sides of the arrows' joystick (``ArrowJoystick``): the arrow going lights its side in the accent, strongest
/// at the edge, and blinks with each repeat. A view of its own, so the knob following a finger draws none of it again.
struct ArrowJoystickSides: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// How many arrows have gone, each repeat counted.
  let count: Int
  /// The joystick's width.
  let side: CGFloat
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    ZStack {
      ForEach(JoystickLook.ways, id: \.arrow) { way in
        ArrowSide(toward: way.toward)
          .fill(
            RadialGradient(
              colors: [Color.accentColor.opacity(JoystickLook.sideInk), Color.accentColor],
              center: .center,
              startRadius: JoystickLook.sideFrom * side,
              endRadius: JoystickLook.sideTo * side
            )
          )
          .keyframeAnimator(initialValue: 1, trigger: reduceMotion ? .zero : count) { shape, light in
            // The side going out keeps its light as it fades, so a turn never flickers.
            shape.opacity(way.arrow == lit ? light : 1)
          } keyframes: { _ in
            MoveKeyframe(Motion.arrowBlink)
            LinearKeyframe(1, duration: Motion.arrowIn)
          }
          .opacity(way.arrow == lit ? 1 : 0)
          .animation(way.arrow == lit ? nil : Motion.strong(Motion.arrowOut), value: lit)
      }
    }
  }
}

#if DEBUG
  #Preview("None lit, and each arrow's side, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([nil, KeyRowKey.up, .right, .down, .left], id: \.self) { lit in
          ArrowJoystickSides(lit: lit, count: 1, side: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale)
            .frame(
              width: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale,
              height: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale
            )
        }
      }
      .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
