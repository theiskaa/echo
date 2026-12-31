import SwiftUI

/// Tells the pictures of the Mac's windows as their card starts to slide out or in, and as it stands or went, so what
/// comes meanwhile waits (``WindowPictures``).
struct WindowCardLanding: ViewModifier {
  /// Whether the card stands, or slides out to.
  let stands: Bool
  /// The while it slides.
  var slides = Wait.windowCard()
  // This card among those of its pictures: turning the device makes another before this one goes.
  @State private var id = UUID()
  @Environment(WindowPictures.self) private var pictures: WindowPictures?

  func body(content: Content) -> some View {
    content
      .task(id: stands) {
        pictures?.hold(for: id, opens: stands)
        if await slides.lasts() {
          pictures?.release(for: id, standing: stands)
        }
      }
      .onDisappear { pictures?.release(for: id, standing: false) }
  }
}
