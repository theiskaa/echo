import SwiftUI

/// Tells the pictures of the Mac's windows as their tiles take off, as the card opens and as it closes, and as they
/// stand or went, so what comes meanwhile waits (``WindowPictures``).
struct WindowCardLanding: ViewModifier {
  let pictures: WindowPictures?
  /// The while the tiles fly.
  var flies = Wait.windowsFly()
  /// Told as the card opens, again too before it went.
  let opens: () -> Void
  // This card among those of its pictures: turning the device makes another before this one goes.
  @State private var id = UUID()
  @Environment(\.windowCardStands) private var stands

  func body(content: Content) -> some View {
    content
      .task(id: stands) {
        pictures?.hold(for: id, opens: stands)
        if stands {
          opens()
        }
        if await flies.lasts() {
          pictures?.release(for: id, standing: stands)
        }
      }
      .onDisappear { pictures?.release(for: id, standing: false) }
  }
}
