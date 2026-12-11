import SwiftUI

/// The picture card's face, edge and shadow, or nothing where the stage draws them itself round what it shows.
struct PictureCardFace: ViewModifier {
  /// Whether the card draws them.
  let drawn: Bool

  @ViewBuilder
  func body(content: Content) -> some View {
    if drawn {
      content
        .cardFace(radius: MainLayout.screenRadius, elevation: .card)
    } else {
      content
    }
  }
}
