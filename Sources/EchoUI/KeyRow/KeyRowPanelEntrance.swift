import SwiftUI

/// The panel of the Mac's commands coming over the keys and going: it shows in a short fade as it grows a little slower
/// from the keys, so it is seen to come from them, and goes in one quick move.
struct KeyRowPanelEntrance: Transition {
  /// Where it grows from.
  let anchor: UnitPoint
  /// Its size as it starts to grow, of its own; 1 where it only fades.
  let from: CGFloat

  func body(content: Content, phase: TransitionPhase) -> some View {
    let fade = Motion.strong(Motion.crossFade)
    // As its tiles lay out, they stand at their size from the start: each tells where it stands as that changes, which
    // drew the panel and told the keys anew on every frame of the growth.
    let growth = KeyRowPanelGrowth(scale: phase.isIdentity ? 1 : from, anchor: anchor)
      .ignoredByLayout()
    return
      content
      .animation(phase.isIdentity ? Motion.panelGrows : fade) {
        $0.modifier(growth)
      }
      .animation(fade) {
        $0.opacity(phase.isIdentity ? 1 : 0)
      }
  }
}
