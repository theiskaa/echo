import SwiftUI

/// The arrow pad's dial above the pad while a finger is on it: the four arrows round glass twice the pad's size, the
/// one going lit in the accent, so the arrow under the finger is still known.
struct ArrowDial: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// Its width and height.
  let side: CGFloat

  var body: some View {
    ArrowChevrons(lit: lit, font: Typography.rowKey)
      .padding(KeyRowLayout.dialInset)
      .frame(width: side, height: side)
      .glassCard(radius: side / 2)
  }
}
