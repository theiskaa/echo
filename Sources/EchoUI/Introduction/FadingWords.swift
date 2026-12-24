import SwiftUI

/// Words that change in their place: the old fade out and then the new fade in, and neither moves, so the two stand in
/// the whole width of their room however long they are.
struct FadingWords: View {
  let words: String
  let alignment: Alignment
  let isEven: Bool

  /// Creates the words.
  ///
  /// - Parameters:
  ///   - words: What they say.
  ///   - alignment: Where in their room they stand.
  ///   - isEven: Whether more than one row of them are of a length, as a title's.
  init(_ words: String, alignment: Alignment = .center, isEven: Bool = false) {
    self.words = words
    self.alignment = alignment
    self.isEven = isEven
  }

  var body: some View {
    ZStack(alignment: alignment) {
      EvenRows(isOn: isEven) {
        Text(words)
          .fixedSize(horizontal: false, vertical: true)
        if isEven {
          Text(wordByWord)
            .hidden()
        }
      }
      .id(words)
      .transition(Motion.introductionSwap)
    }
    .frame(maxWidth: .infinity, alignment: alignment)
    .animation(Motion.introductionFade, value: words)
    // One element whose words change, also while the old are still seen.
    .accessibilityElement()
    .accessibilityLabel(words)
    .accessibilityAddTraits(.isStaticText)
  }

  // A word a row, so as wide as the longest.
  private var wordByWord: String {
    words.replacing(" ", with: "\n")
  }
}

#if DEBUG
  #Preview("Click to change the words") {
    @Previewable @State var isPaired = false
    FadingWords(isPaired ? PreviewStates.introductionNoted.line : PreviewStates.introductionPage.line, isEven: true)
      .font(Typography.introductionLine)
      .multilineTextAlignment(.center)
      .frame(width: PreviewStates.phoneWidth)
      .padding()
      .background(Colors.page)
      .onTapGesture { isPaired.toggle() }
  }
#endif
