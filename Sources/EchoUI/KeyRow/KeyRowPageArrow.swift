import SwiftUI

/// Page Up's ⇞ or Page Down's ⇟ on a key of the keys row, as a Mac prints them: the system's arrow with two bars across
/// its shaft (``KeyRowPageBars``), drawn, as the system's font has neither glyph. Page Down's is Page Up's turned over.
struct KeyRowPageArrow: View {
  /// Whether it points up, as Page Up's does.
  let up: Bool

  var body: some View {
    Image(systemName: KeyRowSymbols.up)
      .overlay {
        // A symbol cut to the bars, not the bars' own fill: on the row's glass a shape is drawn paler than a symbol.
        Image(systemName: KeyRowSymbols.solid)
          .resizable()
          .mask { KeyRowPageBars() }
      }
      .font(Typography.rowKey)
      .rotationEffect(up ? .zero : .radians(.pi))
  }
}

#if DEBUG
  #Preview("Page Up's and Page Down's") {
    HStack(spacing: Spacing.l) {
      ForEach([true, false], id: \.self) { up in
        KeyRowPageArrow(up: up)
      }
    }
    .padding(Spacing.l)
  }
#endif
