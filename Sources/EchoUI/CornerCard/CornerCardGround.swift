import SwiftUI

/// A corner card's ground: glass, the solid card with its hairline edge, or solid with the edge of the keys' glass.
struct CornerCardGround: ViewModifier {
  let face: CornerCardFace

  func body(content: Content) -> some View {
    switch face {
    case .glass:
      content
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Radius.cornerCard, style: .continuous))
    case .card, .solid:
      content
        .background(Colors.padCard, in: solid)
        .overlay {
          solid
            .strokeBorder(Colors.cardStroke, lineWidth: ControlLayout.hairline)
        }
    case .line(let height):
      content
        .frame(minHeight: height)
        .background(Colors.padCard, in: capsule(height))
        .glassEffect(.regular, in: capsule(height))
    }
  }

  // A capsule at the row's height, whose corners a taller card keeps.
  private func capsule(_ height: CGFloat) -> RoundedRectangle {
    RoundedRectangle(cornerRadius: height / 2, style: .continuous)
  }

  private var solid: RoundedRectangle {
    RoundedRectangle(cornerRadius: Radius.panel, style: .continuous)
  }
}
