import SwiftUI

/// The arrows' dial above their joystick while a finger is on it: the joystick on round glass, twice the key's size,
/// the arrow going lit in the accent, so the arrow under the finger is still known.
struct ArrowDial: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// Its width and height.
  let side: CGFloat

  var body: some View {
    ArrowJoystick(lit: lit)
      .scaleEffect(KeyRowLayout.dialScale)
      .frame(width: side, height: side)
      .glassCard(radius: side / 2)
  }
}
