import SwiftUI

/// How the card of the Mac's windows comes and goes: as a drawer of the keys it stands on. It slides out from behind
/// them in one solid piece and back in the same way, so one closed halfway out turns round where it is. It melts away
/// between its place and the keys, or a fold over them, so neither it nor its shade ends there in a line. With Reduce
/// Motion it fades where it stands.
struct WindowCardDrawer: Transition {
  /// Where the keys are from the card.
  let keys: Edge
  /// Between the card and the keys.
  let gap: CGFloat
  /// Whether the person asked for less motion.
  let reduceMotion: Bool

  func body(content: Content, phase: TransitionPhase) -> some View {
    // As far as its shade shows.
    let shade = 2 * WindowCardLayout.shade
    let melts = gap / 2
    let isIn = !phase.isIdentity
    let slides = isIn && !reduceMotion
    content
      .modifier(WindowCardLanding(stands: phase.isIdentity))
      .visualEffect { [keys, gap] card, room in
        card.offset(slides ? Self.way(to: keys, room.size, past: gap + shade) : .zero)
      }
      .opacity(isIn && reduceMotion ? 0 : 1)
      .mask {
        // All round the card its shade shows, but toward the keys nothing past them.
        Rectangle()
          .inset(by: -shade)
          .offset(Self.way(to: keys, .zero, past: melts - shade))
          .blur(radius: melts / 2)
      }
  }

  // Toward the keys, as far as a card of that size is long that way and a little past it.
  private nonisolated static func way(to keys: Edge, _ card: CGSize, past: CGFloat) -> CGSize {
    switch keys {
    case .top: CGSize(width: .zero, height: -card.height - past)
    case .bottom: CGSize(width: .zero, height: card.height + past)
    case .leading: CGSize(width: -card.width - past, height: .zero)
    case .trailing: CGSize(width: card.width + past, height: .zero)
    }
  }
}
