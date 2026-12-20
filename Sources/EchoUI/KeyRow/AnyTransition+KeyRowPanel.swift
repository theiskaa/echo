import SwiftUI

extension AnyTransition {
  /// How the panel of the Mac's commands comes and goes over the keys: fading, and growing from `anchor` too unless
  /// Reduce Motion is on.
  ///
  /// - Parameters:
  ///   - anchor: Where it grows from: the row's foot, or the rail's corner toward the picture.
  ///   - reduceMotion: Whether Reduce Motion is on.
  /// - Returns: The transition.
  static func keyRowPanel(from anchor: UnitPoint, reduceMotion: Bool) -> AnyTransition {
    let fade = AnyTransition(OpacityTransition())
    return reduceMotion
      ? fade : fade.combined(with: AnyTransition(ScaleTransition(KeyRowLayout.panelScale, anchor: anchor)))
  }
}
