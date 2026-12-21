import SwiftUI

/// A corner card's ground: glass, or the solid card with its hairline edge.
struct CornerCardGround: ViewModifier {
  let face: CornerCardFace

  func body(content: Content) -> some View {
    switch face {
    case .glass:
      content
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Radius.cornerCard, style: .continuous))
    case .solid:
      content
        .background(Colors.padCard, in: solid)
        .overlay {
          solid
            .strokeBorder(Colors.cardStroke, lineWidth: ControlLayout.hairline)
        }
    }
  }

  private var solid: RoundedRectangle {
    RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
  }
}
