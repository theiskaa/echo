import SwiftUI

extension AnyTransition {
  /// How the panel of the Mac's commands comes and goes over the keys: fading, and growing from `anchor` too unless
  /// Reduce Motion is on (``KeyRowPanelEntrance``).
  ///
  /// - Parameters:
  ///   - anchor: Where it grows from: the row's foot, or the rail's corner toward the picture.
  ///   - reduceMotion: Whether Reduce Motion is on.
  /// - Returns: The transition.
  static func keyRowPanel(from anchor: UnitPoint, reduceMotion: Bool) -> AnyTransition {
    AnyTransition(KeyRowPanelEntrance(anchor: anchor, from: reduceMotion ? 1 : KeyRowLayout.panelScale))
  }
}
