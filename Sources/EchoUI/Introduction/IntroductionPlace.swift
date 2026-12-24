import SwiftUI

/// A part of an introduction page that stands under what may come, go or grow, and moves with it. With Reduce Motion it
/// is in its new place at once and fades in there, so nothing is seen to slide or to jump. It stays the same view then
/// too, as a new one fading across it would lose the keyboard's focus and VoiceOver's.
struct IntroductionPlace: ViewModifier {
  /// The space a place is told in: a row, a list, all that scrolls or the page, whichever is nearest, so scrolling
  /// isn't a move.
  nonisolated static let space = "introduction"

  /// The room the part's place depends on, if on any: a new one, as a window is resized, is followed without a fade.
  var room = CGSize.zero
  /// How it fades in there: at once, or once words that went from there are gone.
  var comes = Motion.introductionFade
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var isShown = true

  func body(content: Content) -> some View {
    content
      .opacity(isShown ? 1 : 0)
      .onGeometryChange(for: Place.self) { [room] part in
        Place(top: part.frame(in: .named(Self.space)).minY, room: room)
      } action: { old, new in
        if reduceMotion, old.top != new.top, old.room == new.room {
          isShown = false
          withAnimation(comes) {
            isShown = true
          }
        }
      }
  }

  private nonisolated struct Place: Equatable {
    let top: CGFloat
    let room: CGSize
  }
}
