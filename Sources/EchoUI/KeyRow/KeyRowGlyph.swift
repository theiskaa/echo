import SwiftUI

/// What a key of the keys row shows on its face, one size and one weight for every key: a symbol, or ⇞ or ⇟ drawn as
/// one, centred in one box so their optical middles line up; a word on one line on the same middle, as a Mac's keyboard
/// prints "F5", made smaller where it is wider than its key's circle; a long shortcut on two, its modifiers over its
/// key; the arrows' ring of four arrowheads round a dot (``ArrowsGlyph``), its line as thick as the symbols'; and
/// More's four squares.
struct KeyRowGlyph: View {
  let face: KeyRowFace
  /// The most a word takes across; nil where it takes what it needs.
  var wordWidth: CGFloat?
  /// Whether it is a modifier's on the row, drawn a weight heavier than the other keys.
  var strong = false
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var grownSize = KeyRowLayout.glyphSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var grownWord = KeyRowLayout.wordSize
  @ScaledMetric(relativeTo: KeyRowLayout.keyGrowth) private var grownBox = KeyRowLayout.glyphBox
  @Environment(\.keyFaceScale) private var scale

  var body: some View {
    switch face {
    case .word(let word):
      line(word, size: wordSize)
    case .shortcut(let modifiers, let key):
      VStack(spacing: .zero) {
        line(modifiers, size: wordSize * KeyRowLayout.stackedModifiers)
        line(key, size: wordSize * KeyRowLayout.stackedKey)
      }
    case .symbol(let name):
      Image(systemName: name)
        .font(Typography.rowKey(size, strong: strong))
        .frame(width: box, height: box)
    case .pageArrow(let up):
      KeyRowPageArrow(up: up)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    case .arrows:
      ArrowsGlyph()
        .frame(width: box, height: box)
    case .more:
      Image(systemName: KeyRowSymbols.more)
        .font(Typography.rowKey(size))
        .frame(width: box, height: box)
    }
  }

  private var size: CGFloat {
    grownSize * scale
  }

  private var wordSize: CGFloat {
    grownWord * scale
  }

  private var box: CGFloat {
    grownBox * scale
  }

  private func line(_ words: String, size: CGFloat) -> some View {
    Text(words)
      .font(Typography.rowKey(size))
      .lineLimit(1)
      .minimumScaleFactor(KeyRowLayout.wordLeastScale)
      .frame(maxWidth: wordWidth)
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
