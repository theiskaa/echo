import SwiftUI

extension View {
  /// Sets the view on a card in the middle of an introduction page on the Mac, with a hairline edge.
  ///
  /// - Parameter ground: What the card is filled with.
  /// - Returns: The view on its card, cut to the card's corners.
  func introductionCard(ground: Color = Colors.introductionCard) -> some View {
    let card = RoundedRectangle(cornerRadius: IntroductionLayout.cardCorner, style: .continuous)
    return background(ground)
      .clipShape(card)
      .overlay {
        card
          .strokeBorder(Colors.groupStroke, lineWidth: ControlLayout.hairline)
          .allowsHitTesting(false)
      }
  }
}
