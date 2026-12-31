import SwiftUI

/// Stands what has no place of its own on one side of a fold down through its room, as on a Duo half open like a book:
/// past it, where the system puts its own alerts, centred in that half, so no word lies on the crease. With no such
/// fold, or too little room past it (``ViewerLayout/pastFoldLeast``), it is centred in the whole room.
struct PastFold: ViewModifier {
  // Where the room past the fold starts, as it last laid out, zero with none; nil until it has.
  @State private var start: CGFloat?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .frame(maxWidth: .infinity)
      .padding(.leading, start ?? .zero)
      .onGeometryChange(for: CGFloat.self) { proxy in
        ViewerLayout.pastFold(proxy.reserved(divisionsOnly: true), width: proxy.size.width)
      } action: { place in
        // In its place as it comes; it moves only as the device bends.
        withAnimation(start == nil || reduceMotion ? nil : Motion.slide) {
          start = place
        }
      }
  }
}

#if DEBUG
  #Preview("With no fold") {
    MessageWords(message: PreviewStates.lockedUnlock) { _ in }
      .modifier(PastFold())
  }
#endif
