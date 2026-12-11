import SwiftUI

/// A key's face as the keys row draws it, small and still, beside its name in Customize Keys.
struct KeyRowMark: View {
  let cap: KeyRowCap

  var body: some View {
    Group {
      if cap.face == .arrows {
        ArrowChevrons(lit: nil, font: Typography.rowPad, flashes: [:])
          .padding(KeyRowLayout.padInset)
      } else {
        KeyRowGlyph(face: cap.face)
      }
    }
    .frame(width: KeyRowLayout.mark, height: KeyRowLayout.mark)
    .keyRowFill(latch: nil, pressed: false)
    .dynamicTypeSize(...KeyRowLayout.largestText)
    .accessibilityHidden(true)
  }
}
