import SwiftUI

/// The words of a button that opens a Mac, with their symbol, where they have one. Where text is at an accessibility
/// size and the button is too narrow for both, the words stand alone on one line, smaller as they must be, never broken
/// inside a word. As the button turns into another, such as Watch into Try Again, the old words go before the new come.
struct ActionLabel: View {
  /// What the button says.
  let words: String
  /// The symbol before the words; nil for none.
  let symbol: String?
  @Environment(\.dynamicTypeSize) private var textSize
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  var body: some View {
    // In a stack, so the words alone are swapped and not the button with them.
    ZStack {
      fitted
        .id(words)
        .transition(Motion.wordsSwap(still: reduceMotion))
    }
  }

  @ViewBuilder private var fitted: some View {
    if textSize.isAccessibilitySize {
      ViewThatFits(in: .horizontal) {
        label
        Text(words)
          .lineLimit(1)
          .minimumScaleFactor(HomeLayout.buttonLeastScale)
      }
    } else {
      label
    }
  }

  @ViewBuilder private var label: some View {
    if let symbol {
      Label(words, systemImage: symbol)
    } else {
      Text(words)
    }
  }
}

#if DEBUG
  #Preview("With a symbol and without one") {
    VStack(spacing: Spacing.l) {
      ActionLabel(words: PreviewStates.mobilePage.page.open, symbol: PreviewStates.mobilePage.openSymbol)
      ActionLabel(words: PreviewStates.mobileOfflinePage.page.open, symbol: PreviewStates.mobileOfflinePage.openSymbol)
    }
    .sampleOver(Colors.card)
  }
#endif
