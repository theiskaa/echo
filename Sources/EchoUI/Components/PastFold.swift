import SwiftUI

/// Stands what has no place of its own on one side of a fold down through its room, as on a Duo half open like a book:
/// past it, where the system puts its own alerts, centred in that half, so no word lies on the crease. With no such
/// fold, or too little room past it (``ViewerLayout/pastFoldLeast``), it is centred in the whole room.
struct PastFold: ViewModifier {
  // Where the room past the fold starts, as it last laid out; zero with none.
  @State private var start: CGFloat = 0

  func body(content: Content) -> some View {
    content
      .frame(maxWidth: .infinity)
      .padding(.leading, start)
      .onGeometryChange(for: CGFloat.self) { proxy in
        ViewerLayout.pastFold(proxy.reserved(divisionsOnly: true), width: proxy.size.width)
      } action: { place in
        start = place
      }
  }
}

#if DEBUG
  #Preview("With no fold") {
    MessageWords(message: PreviewStates.lockedUnlock) { _ in }
      .modifier(PastFold())
  }
#endif
