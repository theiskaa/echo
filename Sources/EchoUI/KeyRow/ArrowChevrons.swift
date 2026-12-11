import SwiftUI

/// The four arrows' chevrons, each by its edge, the one going lit in the accent: on the arrow pad, where each new
/// arrow gives its chevron a small start, and on the pad's dial.
struct ArrowChevrons: View {
  /// The arrow going; nil while none is.
  let lit: KeyRowKey?
  /// Their type.
  let font: Font
  /// How many times each arrow has lit as it went; each new count gives it its start.
  var flashes: [KeyRowKey: Int] = [:]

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
  }

  private func chevron(_ arrow: KeyRowKey, _ name: String) -> some View {
    Image(systemName: name)
      .font(font)
      .foregroundStyle(arrow == lit ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.secondary))
      .symbolEffect(.bounce, value: flashes[arrow] ?? .zero)
  }
}
