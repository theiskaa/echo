import SwiftUI

/// What a key of the keys row shows on its face, one size and one weight for every key: a symbol, or ⇞ or ⇟ drawn as
/// one, centred in one box so their optical middles line up; a word on one line on the same middle, as a Mac's
/// keyboard prints "F5", made smaller where it is wider than its key's circle; the arrows' joystick at rest; and More's
/// ellipsis.
struct KeyRowGlyph: View {
  let face: KeyRowFace
  /// The most a word takes across; nil where it takes what it needs.
  var wordWidth: CGFloat?
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var size = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var wordSize = KeyRowLayout.wordSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var box = KeyRowLayout.glyphBox
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var well = KeyRowLayout.highlight

  var body: some View {
    switch face {
    case .word(let word):
      Text(word)
        .font(Typography.rowKey(wordSize))
        .lineLimit(1)
        .minimumScaleFactor(KeyRowLayout.wordLeastScale)
        .frame(maxWidth: wordWidth)
    case .glyph(let glyph):
      Text(glyph)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    case .symbol(let name):
      Image(systemName: name)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    case .pageArrow(let up):
      KeyRowPageArrow(up: up)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    case .arrows:
      ArrowJoystick(lit: nil)
        .frame(width: well, height: well)
    case .more:
      Image(systemName: KeyRowSymbols.more)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    }
  }
}

#if DEBUG
  #Preview("A word, a glyph, a symbol, a page arrow, the arrows and More") {
    HStack(spacing: Spacing.l) {
      ForEach([KeyRowKey.escape, .option, .paste, .pageUp, .arrows, .more], id: \.self) { key in
        KeyRowGlyph(face: PreviewStates.keyRowCap(key).face)
      }
    }
    .padding(Spacing.l)
  }
#endif
