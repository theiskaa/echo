import SwiftUI

/// How the card of the Mac's windows comes and goes, on ``Motion/windowsCard``: up out of the keys by its whole height,
/// as a drawer, and back down into them the same way, cut at its own foot so it never slides over a key. With Reduce
/// Motion it only fades.
struct WindowCardEntrance: Transition {
  /// Whether it travels; it only fades otherwise.
  let travels: Bool

  func body(content: Content, phase: TransitionPhase) -> some View {
    let away = !phase.isIdentity
    content
      .visualEffect { [travels] card, room in
        card.offset(y: away && travels ? room.size.height + KeyRowLayout.lift : .zero)
      }
      .mask {
        Rectangle()
          .padding(.top, -WindowCardLayout.shadeRoom)
          .padding(.horizontal, -WindowCardLayout.shadeRoom)
          .padding(.bottom, -KeyRowLayout.lift)
      }
      .opacity(away && !travels ? 0 : 1)
  }
}
