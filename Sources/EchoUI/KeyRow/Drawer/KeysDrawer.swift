import SwiftUI

/// How a card on the keys comes and goes (``DrawerCard``), the panel of the Mac's commands and the card of its windows
/// alike: as a drawer of the keys it stands on. It slides out from behind them in one solid piece and back in the same
/// way, so one closed halfway out turns round where it is. It melts away between its place and the keys, or a fold over
/// them, so neither it nor its shade ends there in a line. With Reduce Motion it fades where it stands.
struct KeysDrawer: Transition {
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
    content
      .environment(\.drawerStands, phase.isIdentity)
      .opacity(phase.isIdentity || !reduceMotion ? 1 : 0)
      .mask {
        // All round the card its shade shows, but toward the keys nothing past them.
        Rectangle()
          .inset(by: -shade)
          .offset(keys.way(melts - shade, melts - shade))
          .blur(radius: melts / 2)
      }
  }
}
