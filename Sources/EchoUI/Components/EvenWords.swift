import SwiftUI

/// Words on as few rows as their room takes, the rows about as long as each other, so the last never holds a word or
/// two alone, and no word broken to make them so (``EvenRows``). They are as wide as their longest row.
struct EvenWords: View {
  let words: String

  /// Creates the words.
  ///
  /// - Parameter words: What they say.
  init(_ words: String) {
    self.words = words
  }

  var body: some View {
    EvenRows {
      Text(words)
        .fixedSize(horizontal: false, vertical: true)
      Text(wordByWord)
        .hidden()
    }
  }

  // A word a row, so as wide as the longest.
  private var wordByWord: String {
    words.replacing(" ", with: "\n")
  }
}

#if DEBUG
  #Preview("One line, and two where the second would hold a word") {
    VStack(spacing: Spacing.l) {
      ForEach([PreviewStates.matched, PreviewStates.ended], id: \.title) { message in
        EvenWords(message.body)
          .font(Typography.body)
          .frame(width: ViewerLayout.messageWidth)
      }
    }
    .multilineTextAlignment(.center)
    .sampleOver(Colors.card)
  }
#endif
