import SwiftUI

/// A window's tile lifting off the window in the Mac's picture as the card opens, and landing back on it as the card
/// closes, as Mission Control's windows do: a tile shows its window's top, so where the two lie over each other they
/// are one picture. A window with no place in the picture, as one on another display, rises a little in its tile's
/// place. It only moves and scales what is drawn, so nothing is laid out again on the way. With Reduce Motion it fades.
struct WindowFlight: ViewModifier {
  /// Where the window is in the picture, on the glass; nil where it isn't.
  let from: CGRect?
  /// Its place among the tiles, front to back: each leaves a moment after the one before.
  let turn: Int
  @Environment(\.windowCardStands) private var stands
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    content
      .visualEffect { [away = !stands && !reduceMotion, from] tile, room in
        let place = room.frame(in: .global)
        let start = from ?? WindowCardLayout.waits(under: place)
        return
          tile
          .scaleEffect(away ? start.width / max(place.width, 1) : 1, anchor: .topLeading)
          .offset(x: away ? start.minX - place.minX : .zero, y: away ? start.minY - place.minY : .zero)
      }
      .animation(reduceMotion ? nil : Motion.windowFlight(turn), value: stands)
      .animation(stands ? Motion.windowLifts : Motion.windowLands) {
        $0.opacity(stands ? 1 : 0)
      }
      // The one in front stays over those behind it.
      .zIndex(-Double(turn))
  }
}

#if DEBUG
  #Preview("Tap: a window between its place in the picture and its tile") {
    @Previewable @State var stands = true
    Colors.accentSoft
      .frame(width: PreviewStates.phoneWidth / 2, height: WindowCardLayout.tallest / 2)
      .modifier(WindowFlight(from: CGRect(origin: .zero, size: CGSize(width: 60, height: 60)), turn: 0))
      .environment(\.windowCardStands, stands)
      .onTapGesture { withAnimation { stands.toggle() } }
  }
#endif
