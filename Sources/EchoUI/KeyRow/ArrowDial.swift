import SwiftUI

/// The arrows' dial above their joystick while a finger holds it: the joystick on round glass, three times the key's
/// size, standing far enough above the key that the thumb never hides it (``KeyRowLayout/dialLift``), its arrowheads
/// drawn and the arrow going lit in the accent with an arc on its side, so the arrow under the finger is still known.
struct ArrowDial: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// The knob's lean, as the finger has it on the key; nil while none holds it.
  var knob: CGSize?
  /// Its width and height.
  let side: CGFloat

  var body: some View {
    ArrowJoystick(lit: lit, look: .dial, knob: knob)
      .frame(width: side, height: side)
      .glassCard(radius: side / 2)
  }
}

#if DEBUG
  #Preview("At rest, and with the up arrow going, light and dark") {
    LightAndDark {
      HStack(spacing: Spacing.l) {
        ForEach([nil, PreviewStates.keyRowLitBeat.lit], id: \.self) { lit in
          ArrowDial(lit: lit, side: KeyRowFit.key(KeyRowLayout.key) * KeyRowLayout.dialScale)
        }
      }
      .padding(Spacing.l)
      .background(PreviewStates.wallpaper)
    }
  }
#endif
