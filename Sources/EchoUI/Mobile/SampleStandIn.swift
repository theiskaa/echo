#if DEBUG
  import SwiftUI

  /// Stands a sample's stand-in for the Mac's picture where the picture stands in its card's room, with the corner the
  /// stage rounds its layer by. With no live stage over it, it also draws what the stage draws round the picture in
  /// the product: the card's face, edge and shadow, and the control ring while the sample's visit controls the Mac.
  struct SampleStandIn: ViewModifier {
    /// Whether a live stage stands over it, which draws the card and the ring itself.
    let onStage: Bool
    /// Whether the sample's visit controls the Mac.
    let controlling: Bool

    func body(content: Content) -> some View {
      face(content.clipShape(shape))
        .modifier(AtPictureFrame())
    }

    @ViewBuilder
    private func face(_ picture: some View) -> some View {
      if onStage {
        picture
      } else {
        picture
          .overlay {
            shape
              .stroke(Color.accentColor, lineWidth: ViewerLayout.ring * 2)
              .clipShape(shape)
              .opacity(controlling ? 1 : 0)
          }
          .cardFace(radius: MainLayout.screenRadius)
          .background {
            shape
              .fill(StageCardLook.ground)
              .elevation(.card)
          }
      }
    }

    private var shape: RoundedRectangle {
      RoundedRectangle(cornerRadius: MainLayout.screenRadius, style: .continuous)
    }
  }
#endif
