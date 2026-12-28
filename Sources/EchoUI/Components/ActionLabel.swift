import SwiftUI

/// The words of a button that opens a Mac, with their symbol, where they have one. Where text is at an accessibility
/// size and the button is too narrow for both, the words stand alone on one line, smaller as they must be, never broken
/// inside a word.
struct ActionLabel: View {
  /// What the button says.
  let words: String
  /// The symbol before the words; nil for none.
  let symbol: String?
  @Environment(\.dynamicTypeSize) private var textSize

  var body: some View {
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
