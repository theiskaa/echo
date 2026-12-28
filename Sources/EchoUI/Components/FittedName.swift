import SwiftUI

/// A Mac's name on a card: on one line in the first of its fonts that fits, or, where none does, on two in the last.
/// Where text is at an accessibility size it keeps its first font and takes the lines it needs, smaller only where a
/// word would break (``WholeWords``).
struct FittedName: View {
  let name: String
  /// The largest first.
  let fonts: [Font]
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    if textSize.isAccessibilitySize {
      WholeWords(words: name)
        .font(fonts.first)
    } else {
      ViewThatFits(in: .horizontal) {
        ForEach(fonts.indices, id: \.self) { step in
          Text(name)
            .font(fonts[step])
            .lineLimit(1)
        }
        Text(name)
          .font(fonts.last)
          .lineLimit(2)
          .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

#if DEBUG
  #Preview("Whole, a step smaller, and on two lines") {
    VStack(alignment: .leading, spacing: Spacing.l) {
      ForEach([CGFloat(240), 200, 120], id: \.self) { width in
        FittedName(name: PreviewStates.homeStudio.summary.name, fonts: Typography.cardName)
          .frame(width: width, alignment: .leading)
      }
    }
    .padding()
  }
#endif
