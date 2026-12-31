import SwiftUI

/// What lies under the glass of all that stands on a picture in full screen, in the glass's own shape: the page's
/// colour, with a little of the picture let through. Glass alone takes on so much of the Mac's screen that its signs
/// are lost, light ones over a white document and dark ones over a black editor. Nearly solid with Increase Contrast.
struct FullScreenGround<Glass: Shape>: View {
  let glass: Glass
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    glass
      .fill(Colors.page.opacity(contrast == .increased ? KeyRowLayout.pictureGroundStrong : KeyRowLayout.pictureGround))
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
        .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
