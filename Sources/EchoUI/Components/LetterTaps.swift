import SwiftUI

/// Tells which letter of a view's first text a tap is on, however the text wrapped, whichever way it reads.
struct LetterTaps: ViewModifier {
  /// The text, as it is drawn.
  let text: String
  /// Receives the letter, counted from the text's start; nil for a tap on none.
  let tapped: (Int?) -> Void

  func body(content: Content) -> some View {
    content.overlayPreferenceValue(Text.LayoutKey.self) { layouts in
      GeometryReader { view in
        Color.clear
          .contentShape(.rect)
          .onTapGesture { point in
            let place = LettersPlace(text, layouts, in: view, .local)
            tapped(place.letter(at: point))
          }
      }
    }
  }
}
