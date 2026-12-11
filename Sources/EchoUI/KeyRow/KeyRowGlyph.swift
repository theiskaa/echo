import SwiftUI

/// What a key of the keys row shows on its face: a word set small on one line, as a Mac's keyboard prints "esc" or
/// "F5", made smaller where it is too long for its key; a glyph, a symbol, ⇞ or ⇟ set larger; the arrows' joystick at
/// rest, and More's ellipsis, light as it is.
struct KeyRowGlyph: View {
  let face: KeyRowFace

  var body: some View {
    switch face {
    case .word(let word):
      Text(word)
        .font(Typography.rowKeyWord)
        .lineLimit(1)
        .minimumScaleFactor(Typography.oneLineLeastScale)
        .padding(.horizontal, KeyRowLayout.wordInset)
    case .glyph(let glyph):
      Text(glyph)
        .font(Typography.rowKey)
    case .symbol(let name):
      Image(systemName: name)
        .font(Typography.rowKey)
    case .pageArrow(let up):
      KeyRowPageArrow(up: up)
    case .arrows:
      ArrowJoystick(lit: nil)
    case .more:
      Image(systemName: KeyRowSymbols.more)
        .font(Typography.rowKeyLight)
    }
  }
}
