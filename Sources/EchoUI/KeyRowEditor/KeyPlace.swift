import SwiftUI

/// The empty place at the end of a part in Customize Keys that takes another key: a tile's outline in dashes, smaller in
/// less room, at the start of all the room it is given, where a dragged key can be let go. Ringed in the accent while one
/// is over it.
struct KeyPlace: View {
  /// Whether a dragged key is over it.
  var isTarget = false

  var body: some View {
    RoundedRectangle(cornerRadius: KeyRowLayout.tileCorner, style: .continuous)
      .strokeBorder(isTarget ? AnyShapeStyle(Color.accentColor) : AnyShapeStyle(.tertiary), style: stroke)
      .frame(maxWidth: KeyRowLayout.editorTile, maxHeight: KeyRowLayout.editorTile)
      .frame(maxWidth: .infinity, alignment: .leading)
      .contentShape(Rectangle())
      .accessibilityHidden(true)
  }

  private var stroke: StrokeStyle {
    isTarget
      ? StrokeStyle(lineWidth: KeyRowLayout.editorRing)
      : StrokeStyle(lineWidth: 1, dash: KeyRowLayout.editorDash)
  }
}

#if DEBUG
  #Preview("Empty, and with a dragged key over it, light and dark") {
    LightAndDark {
      HStack(spacing: KeyRowLayout.editorGap) {
        KeyPlace()
        KeyPlace(isTarget: true)
      }
      .padding()
      .background(Colors.listCard)
    }
  }
#endif
