import SwiftUI

/// What lies on the glass of all that stands on a picture in full screen, under its signs and in the glass's own shape:
/// the page's colour, with a little of the picture let through. Glass alone takes on so much of the Mac's screen that
/// its signs are lost, light ones over a white document and dark ones over a black editor. It goes on the glass, as
/// glass over it stays as bright as a white document beside it. Nearly solid with Increase Contrast, and nothing off a
/// picture (``SwiftUICore/EnvironmentValues/onPicture``).
struct FullScreenGround<Glass: Shape>: View {
  let glass: Glass
  @Environment(\.colorSchemeContrast) private var contrast
  @Environment(\.onPicture) private var onPicture

  var body: some View {
    glass
      .fill(Colors.page.opacity(contrast == .increased ? KeyRowLayout.pictureGroundStrong : KeyRowLayout.pictureGround))
      .opacity(onPicture ? 1 : 0)
  }
}

extension FullScreenGround<Capsule> {
  /// The ground of a capsule of glass, or a circle of it.
  init() {
    glass = Capsule()
  }
}

#if DEBUG
  #Preview("Under glass over a wallpaper, light and dark") {
    LightAndDark {
      FullScreenGround()
        .frame(width: KeyRowLayout.key * 2, height: KeyRowLayout.key)
        .glassEffect(.regular, in: .capsule)
        .padding()
        .environment(\.onPicture, true)
        .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
