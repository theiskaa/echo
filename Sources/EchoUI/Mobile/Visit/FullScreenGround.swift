import SwiftUI

/// What lies under the glass of all that stands on a picture in full screen, in the glass's own shape: the page's
/// colour, with a little of the picture let through. Glass alone takes on so much of the Mac's screen that its signs
/// are lost, light ones over a white document and dark ones over a black editor. Nearly solid with Increase Contrast.
struct FullScreenGround: View {
  @Environment(\.colorSchemeContrast) private var contrast

  var body: some View {
    Capsule()
      .fill(Colors.page.opacity(contrast == .increased ? FullScreenLayout.groundStrong : FullScreenLayout.ground))
  }
}

#if DEBUG
  #Preview("Under glass over a wallpaper, light and dark") {
    LightAndDark {
      FullScreenHandle(side: .leading, name: "Show Controls", isOut: false, travel: .zero) {}
        .padding()
        .sampleOver(PreviewStates.wallpaper)
    }
  }
#endif
