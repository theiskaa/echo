import SwiftUI

/// A key's face as the keys row draws it, small and still, beside its name in Customize Keys.
struct KeyRowMark: View {
  let cap: KeyRowCap

  var body: some View {
    KeyRowGlyph(face: cap.face)
      .frame(width: KeyRowLayout.mark, height: KeyRowLayout.mark)
      .keyRowFill(latch: nil, pressed: false, circle: nil)
      .dynamicTypeSize(...KeyRowLayout.largestText)
      .accessibilityHidden(true)
  }
}

#if DEBUG
  #Preview("A word, a glyph and the arrows") {
    HStack(spacing: Spacing.s) {
      ForEach([KeyRowKey.escape, .command, .arrows], id: \.self) { key in
        KeyRowMark(cap: PreviewStates.keyRowCap(key))
      }
    }
    .padding()
    .background(Palette.listCard)
  }
#endif
