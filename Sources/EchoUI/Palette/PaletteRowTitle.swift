import SwiftUI

/// A row's name with the letters that matched what was typed in bold, as Rex marks why a row is there.
struct PaletteRowTitle: View {
  let title: String
  /// The matched letters, by their places in the name.
  let matched: Range<Int>?

  var body: some View {
    Text(marked)
  }

  private var marked: AttributedString {
    var text = AttributedString(title)
    guard let matched, matched.lowerBound >= .zero, matched.upperBound <= text.characters.count else {
      return text
    }
    let start = text.characters.index(text.startIndex, offsetBy: matched.lowerBound)
    let end = text.characters.index(text.startIndex, offsetBy: matched.upperBound)
    text[start..<end].inlinePresentationIntent = .stronglyEmphasized
    return text
  }
}

#if DEBUG
  #Preview("Matched letters in bold, and none") {
    VStack(alignment: .leading, spacing: Spacing.m) {
      ForEach(PreviewStates.paletteSearching.rows) { row in
        PaletteRowTitle(title: row.title, matched: row.matched)
      }
      ForEach(PreviewStates.palette.rows.prefix(2)) { row in
        PaletteRowTitle(title: row.title, matched: row.matched)
      }
    }
    .padding()
  }
#endif
