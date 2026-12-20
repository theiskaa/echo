#if DEBUG
  import SwiftUI

  /// Stands what stands in for the picture, as a sample's still picture, where the picture stands in the card's room
  /// (``EnvironmentValues/pictureFrame``); with no frame told, it fills what it is given. For samples alone.
  struct AtPictureFrame: ViewModifier {
    @Environment(\.pictureFrame) private var frame

    func body(content: Content) -> some View {
      if let frame {
        content
          .frame(width: frame.width, height: frame.height)
          .position(x: frame.midX, y: frame.midY)
      } else {
        content
      }
    }
  }
#endif
