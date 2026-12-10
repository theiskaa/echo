import SwiftUI

/// What a key of the keys row shows on its face: a word set small, two lines at most, as a Mac's keyboard prints
/// "page down"; a glyph or a symbol set larger. The arrow pad and the paste button draw their own.
struct KeyRowGlyph: View {
  let face: KeyRowFace

  var body: some View {
    switch face {
    case .word(let word):
      Text(word)
        .font(Typography.rowKeyWord)
        .multilineTextAlignment(.center)
        .lineLimit(2)
        .minimumScaleFactor(Typography.oneLineLeastScale)
        .padding(.horizontal, KeyRowLayout.wordInset)
    case .glyph(let glyph):
      Text(glyph)
        .font(Typography.rowKey)
    case .symbol(let name):
      Image(systemName: name)
        .font(Typography.rowKey)
    case .arrows, .paste:
      EmptyView()
    }
  }
}
