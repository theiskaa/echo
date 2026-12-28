import SwiftUI

/// A key in Customize Keys: its face as the keys row draws it, on a tile of its own, still. Ringed while a dragged key
/// is over it that would take its place.
struct KeyTile: View {
  let cap: KeyRowCap
  /// Whether a dragged key is over it.
  var isTarget = false

  var body: some View {
    KeyRowGlyph(face: cap.face, wordWidth: KeyRowLayout.editorTile)
      .frame(width: KeyRowLayout.editorTile, height: KeyRowLayout.editorTile)
      .background(Colors.fill, in: shape)
      // On the card's own colour, so lifted off the card it looks as it does on it, with no shadow showing through.
      .background(Colors.listCard, in: shape)
      .overlay {
        shape
          .strokeBorder(isTarget ? Colors.secondaryLabel : .clear, lineWidth: KeyRowLayout.editorRing)
      }
      .dynamicTypeSize(...KeyRowLayout.largestText)
      .accessibilityHidden(true)
  }

  private var shape: RoundedRectangle {
    RoundedRectangle(cornerRadius: KeyRowLayout.tileCorner, style: .continuous)
  }
}

#if DEBUG
  #Preview("A word, a glyph and the arrows, and one a dragged key is over, light and dark") {
    LightAndDark {
      HStack(spacing: KeyRowLayout.editorGap) {
        ForEach([KeyRowKey.escape, .command, .arrows], id: \.self) { key in
          KeyTile(cap: PreviewStates.keyRowCap(key))
        }
        KeyTile(cap: PreviewStates.keyRowCap(.shift), isTarget: true)
      }
      .padding()
      .background(Colors.listCard)
    }
  }
#endif
