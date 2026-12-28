import SwiftUI

/// Words that break only between words: at an accessibility size, where the longest is wider than the room, as
/// "Alexander’s" is on an iPhone, all of them take the largest size at which it fits. There a name whose words are held
/// together breaks between them too, as it seldom has a line of its own. The font is the caller's.
struct WholeWords: View {
  let words: String
  /// Whether their rows are about as long as each other (``EvenWords``).
  var isEven = false
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
    if textSize.isAccessibilitySize {
      ViewThatFits(in: .horizontal) {
        ForEach(sizes, id: \.self) { size in
          LongestWordLayout {
            text(parted)
            Text(parted.replacing(" ", with: "\n"))
              .hidden()
          }
          .dynamicTypeSize(size)
        }
      }
    } else {
      text(words)
    }
  }

  private var parted: String {
    words.replacing("\u{00A0}", with: " ")
  }

  @ViewBuilder
  private func text(_ words: String) -> some View {
    if isEven {
      EvenWords(words)
    } else {
      Text(words)
        .fixedSize(horizontal: false, vertical: true)
    }
  }

  private var sizes: [DynamicTypeSize] {
    DynamicTypeSize.allCases
      .filter { $0 <= textSize && $0 >= .large }
      .reversed()
  }
}

#if DEBUG
  #Preview("At the largest text, in an iPhone SE's width") {
    WholeWords(words: "\("Alexander’s MacBook Pro".inSentence) is locked", isEven: true)
      .font(Typography.stateTitle)
      .multilineTextAlignment(.center)
      .frame(width: PreviewStates.phoneWidth)
      .dynamicTypeSize(.accessibility5)
  }
#endif
