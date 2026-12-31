import SwiftUI

/// A window's tile lifting off the window in the Mac's picture as the card opens, and landing back on it as the card
/// closes, as Mission Control's windows do: a tile shows its window's top, so where the two lie over each other they
/// are one picture. A window with no place in the picture, as one on another display, rises a little in its tile's
/// place. One the person chose goes over the others to where its window will be, as the picture goes there, and the
/// others go at once where they are. It only moves and scales what is drawn, so nothing is laid out again on the way.
/// With Reduce Motion it stays where it is, and all of them fade (``WindowCardEdges``).
struct WindowFlight: ViewModifier {
  /// Where the window is in the picture, on the glass, or will be where it was chosen; nil where it isn't. Asked as
  /// the card opens and again as it closes, as the picture may have moved since.
  let from: () -> CGRect?
  /// Its place among the tiles, front to back: each leaves a moment after the one before.
  let turn: Int
  /// Whether it was chosen as the card closes, rather than another; nil where none was.
  var isChosen: Bool?
  @Environment(\.windowCardStands) private var stands
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    let from = from()
    // Whether it has a window to land on as the card closes; one with none goes at once where it is.
    let lands = from != nil && isChosen != false && !reduceMotion
    return
      content
      .visualEffect { [away = !stands && !reduceMotion && isChosen != false, from] tile, room in
        let place = room.frame(in: .global)
        let start = from ?? WindowCardLayout.waits(under: place)
        return
          tile
          .scaleEffect(away ? start.width / max(place.width, 1) : 1, anchor: .topLeading)
          .offset(x: away ? start.minX - place.minX : .zero, y: away ? start.minY - place.minY : .zero)
      }
      .animation(reduceMotion ? nil : stands ? Motion.windowFlight(turn) : Motion.windowReturn(turn), value: stands)
      .animation(Motion.windowLifts) {
        $0.opacity(stands || lands ? 1 : 0)
      }
      // The one in front stays over those behind it.
      .zIndex(isChosen == true ? 1 : -Double(turn))
  }
}

#if DEBUG
  #Preview("Tap: a window between its place in the picture and its tile") {
    @Previewable @State var stands = true
    Colors.accentSoft
      .frame(width: PreviewStates.phoneWidth / 2, height: WindowCardLayout.tallest / 2)
      .modifier(WindowFlight(from: { CGRect(origin: .zero, size: CGSize(width: 60, height: 60)) }, turn: 0))
      .environment(\.windowCardStands, stands)
      .onTapGesture { withAnimation { stands.toggle() } }
  }
#endif
