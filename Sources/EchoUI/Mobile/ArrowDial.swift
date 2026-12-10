import SwiftUI

/// The arrow pad's dial above the pad while a finger is on it: the four arrows round glass twice the pad's size, the
/// one going lit in the accent, so the arrow under the finger is still known.
struct ArrowDial: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// Its width and height.
  let side: CGFloat

  var body: some View {
    ZStack {
      chevron(.up, KeyRowSymbols.padUp)
        .frame(maxHeight: .infinity, alignment: .top)
      chevron(.down, KeyRowSymbols.padDown)
        .frame(maxHeight: .infinity, alignment: .bottom)
      chevron(.left, KeyRowSymbols.padLeft)
        .frame(maxWidth: .infinity, alignment: .leading)
      chevron(.right, KeyRowSymbols.padRight)
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
    .padding(KeyRowLayout.dialInset)
    .frame(width: side, height: side)
    .glassCard(radius: side / 2)
  }

  private func chevron(_ arrow: KeyRowKey, _ name: String) -> some View {
    Image(systemName: name)
      .font(Typography.rowKey)
      .foregroundStyle(arrow == lit ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.secondary))
  }
}
