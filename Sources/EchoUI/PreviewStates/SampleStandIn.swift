#if DEBUG
  import SwiftUI

  /// Stands a sample's stand-in for the Mac's picture where the picture stands in its card's room, with the corner the
  /// stage rounds its layer by, and what the stage draws round the picture in the product: the card's face, edge and
  /// shadow, and the control ring while the sample's visit controls the Mac. As the stage's card, it casts no shadow
  /// while the trackpad stands under it. A live stage draws these itself, in the stand-in's place.
  struct SampleStandIn: ViewModifier {
    /// Whether the sample's visit controls the Mac.
    let controlling: Bool
    /// Whether the trackpad stands under the picture, where the card casts no shadow.
    var padUnder = false
    /// Whether the picture fills the glass, with no card round it.
    var fills = false

    func body(content: Content) -> some View {
      content
        .clipShape(shape)
        .overlay {
          shape
            .stroke(Color.accentColor, lineWidth: ViewerLayout.ring * 2)
            .clipShape(shape)
            .opacity(controlling && !fills ? 1 : 0)
        }
        .cardFace(radius: radius)
        .background {
          shape
            .fill(StageCardLook.ground)
            .shadow(
              color: padUnder ? .clear : StageCardLook.shadow,
              radius: StageCardLook.shadowRadius,
              y: StageCardLook.shadowDrop
            )
        }
        .modifier(AtPictureFrame())
    }

    private var shape: RoundedRectangle {
      RoundedRectangle(cornerRadius: radius, style: .continuous)
    }

    private var radius: CGFloat {
      fills ? .zero : MainLayout.screenRadius
    }
  }
#endif
