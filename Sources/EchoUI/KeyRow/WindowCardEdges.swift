import SwiftUI

/// The edges the windows of their card scroll under, fading (``ScrollFades``), and not there while the windows fly
/// between the card and the Mac's picture (``WindowFlight``). The windows fade as one picture as they leave and land,
/// so none shows through another. On the scroll view itself, whose place it reads.
struct WindowCardEdges: ViewModifier {
  // How tall the fade at each edge is.
  @State private var fades = ScrollFades()
  @Environment(\.windowCardStands) private var stands
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .onScrollGeometryChange(for: ScrollFades.self) { scroll in
        ScrollFades(scroll, most: WindowCardLayout.fade)
      } action: { _, now in
        fades = now
      }
      .fadingEdges(top: fades.top, foot: fades.foot, past: stands || reduceMotion ? .zero : WindowCardLayout.flight)
      .animation(Motion.windowCard, value: stands)
      .compositingGroup()
      .animation(stands ? Motion.windowLifts : Motion.windowLands) {
        $0.opacity(stands ? 1 : 0)
      }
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
