import SwiftUI

/// The edges the windows of their card scroll under, fading (``ScrollFades``). On the scroll view itself, whose place
/// it reads, and apart from the card, so scrolling draws nothing else of it again.
struct WindowCardEdges: ViewModifier {
  // How tall the fade at each edge is.
  @State private var fades = ScrollFades()

  func body(content: Content) -> some View {
    content
      .onScrollGeometryChange(for: ScrollFades.self) { scroll in
        ScrollFades(scroll, most: WindowCardLayout.fade)
      } action: { _, now in
        fades = now
      }
      .fadingEdges(top: fades.top, foot: fades.foot)
  }
}

#if DEBUG
  #Preview("Faded at its foot, and at its top once scrolled") {
    ScrollView {
      Colors.accentSoft
        .frame(height: WindowCardLayout.tallest)
    }
    .modifier(WindowCardEdges())
    .frame(width: WindowCardLayout.tallest / 2, height: WindowCardLayout.tallest / 2)
    .padding()
  }
#endif
