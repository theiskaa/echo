import SwiftUI

/// The picture on a window's tile, from its top down, which alone reads the pictures as they come
/// (``WindowPictures``). Until its picture comes, or where the Mac has none of it, its app's icon stands there.
struct WindowTilePicture: View {
  let window: WindowCardState.Window
  @Environment(\.displayScale) private var scale
  @Environment(WindowPictures.self) private var pictures: WindowPictures?

  var body: some View {
    let image = pictures?.images[window.id]
    ZStack(alignment: .top) {
      if let image {
        Image(decorative: image, scale: scale)
          .resizable()
          .interpolation(.high)
          .scaledToFill()
          .transition(.opacity)
      } else {
        Colors.fillPressed
          .overlay { WindowTileIcon(icon: window.icon, side: WindowCardLayout.nameIcon) }
          .transition(.opacity)
      }
    }
    .animation(Motion.strong(Motion.crossFade), value: image == nil)
  }
}

#if DEBUG
  #Preview("Once it came, and before") {
    HStack(spacing: WindowCardLayout.gap) {
      ForEach([PreviewStates.windowPictures, WindowPictures()], id: \.images.count) { pictures in
        WindowTilePicture(window: PreviewStates.windowCard.windows[0])
          .environment(pictures)
          .frame(width: WindowCardLayout.tallest / 2, height: WindowCardLayout.tallest / 4, alignment: .top)
          .clipped()
      }
    }
    .padding()
  }
#endif
