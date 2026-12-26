import SwiftUI

/// What a key of the keys row shows on its face, one size and one weight for every key: a symbol, or ⇞ or ⇟ drawn as
/// one, centred in one box so their optical middles line up; a word on one line on the same middle, as a Mac's
/// keyboard prints "F5", made smaller where it is wider than its key's circle; the arrows' ring of arrowheads, a step
/// larger so the mostly empty ring reads as much as the keyboard beside it; and More's four squares.
struct KeyRowGlyph: View {
  let face: KeyRowFace
  /// The most a word takes across; nil where it takes what it needs.
  var wordWidth: CGFloat?
  /// Whether it is a modifier's on the row, drawn a weight heavier than the other keys.
  var strong = false
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var size = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var wordSize = KeyRowLayout.wordSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var box = KeyRowLayout.glyphBox
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var arrowsSize = KeyRowLayout.arrowsSize

  var body: some View {
    switch face {
    case .word(let word):
      Text(word)
        .font(Typography.rowKey(wordSize))
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
        .frame(maxWidth: wordWidth)
    case .symbol(let name):
      Image(systemName: name)
        .font(Typography.rowKey(size, strong: strong))
        .frame(width: box, height: box)
    case .pageArrow(let up):
      KeyRowPageArrow(up: up)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    case .arrows:
      Image(systemName: KeyRowSymbols.arrows)
        .font(Typography.rowKey(arrowsSize))
        .frame(width: box, height: box)
    case .more:
      Image(systemName: KeyRowSymbols.more)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    }
  }
}

#if DEBUG
  #Preview("Symbols, a word, a page arrow, the arrows and More") {
    HStack(spacing: Spacing.l) {
      ForEach([KeyRowKey.escape, .option, .paste, .function(5), .pageUp, .arrows, .more], id: \.self) { key in
        KeyRowGlyph(face: PreviewStates.keyRowCap(key).face)
      }
    }
    .padding(Spacing.l)
  }
#endif
