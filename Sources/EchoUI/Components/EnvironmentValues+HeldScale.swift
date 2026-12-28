import SwiftUI

extension EnvironmentValues {
  /// How large a button is while it is held, of its size (``HeldScale``): a little smaller on iOS, where a finger hides
  /// the fill that darkens under it, and on the Mac its own size but in the introduction.
  @Entry var heldScale: CGFloat = Platform.pick(mac: 1, mobile: Motion.held)
}
