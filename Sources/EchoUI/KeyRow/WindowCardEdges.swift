import SwiftUI

/// The edges the windows of their card scroll under, fading (``ScrollFades``), and not there while the windows fly
/// between the card and the Mac's picture (``WindowFlight``).
struct WindowCardEdges: ViewModifier {
  let fades: ScrollFades
  @Environment(\.windowCardStands) private var stands
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .fadingEdges(top: fades.top, foot: fades.foot, past: stands || reduceMotion ? .zero : WindowCardLayout.flight)
      .animation(Motion.windowCard, value: stands)
  }
}

#if DEBUG
  #Preview("Faded at both edges") {
    Colors.accentSoft
      .modifier(WindowCardEdges(fades: PreviewStates.windowFades))
      .frame(width: WindowCardLayout.tallest / 2, height: WindowCardLayout.tallest / 2)
      .padding()
  }
#endif
