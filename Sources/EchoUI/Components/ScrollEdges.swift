import SwiftUI

/// The edges what scrolls on a card goes under, fading (``ScrollFades``), so it shows that there is more. On the scroll
/// view itself, whose place it reads, and apart from the card, so scrolling draws nothing else of it again.
struct ScrollEdges: ViewModifier {
  /// The tallest a fade is.
  let most: CGFloat
  // How tall the fade at each edge is.
  @State private var fades = ScrollFades()

  func body(content: Content) -> some View {
    content
      .onScrollGeometryChange(for: ScrollFades.self) { scroll in
        ScrollFades(scroll, most: most)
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
    .modifier(ScrollEdges(most: WindowCardLayout.fade))
    .frame(width: WindowCardLayout.tallest / 2, height: WindowCardLayout.tallest / 2)
    .padding()
  }
#endif
