import SwiftUI

extension Motion {
  /// How long what gives way to the next in its place takes to go, as where a Mac stands in the bar over a visit or
  /// the bar's mode symbol as the visit switches between watching and controlling, in seconds.
  static let swapOut = 0.12
  /// How long the next takes to come once what it replaces is gone, in seconds: the two within the mode's spring.
  static let swapIn = 0.18
  /// How small a symbol swapped for another goes as it leaves and starts as it comes, as the system's replace does.
  static let swapScale = 0.5
  /// The next coming once what it replaces is gone.
  static var swapComing: Animation {
    let coming = eased(swapIn)
    return coming.delay(swapOut)
  }

  /// Words giving way to others in their place: the old fade out first and the new fade in once they are gone, so the
  /// two are never drawn over each other and the wider never shows past the narrower. With Reduce Motion the two fade
  /// across each other at once, so the place is never empty.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func wordsSwap(still: Bool) -> some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(still ? reduced : swapComing),
      removal: OpacityTransition()
        .animation(still ? reduced : eased(swapOut))
    )
  }

  /// A card on the keys giving way to another in its place, as the panel of the Mac's commands to the card of its
  /// windows: whichever of the two is drawn `over` the other fades in on it or off it, and the one under is there first
  /// and goes last, so what is behind them never shows through between.
  ///
  /// - Parameter over: Whether it is the one drawn over the other.
  /// - Returns: The transition.
  @MainActor static func cardSwap(over: Bool) -> some Transition {
    let after = eased(swapOut)
      .delay(swapIn)
    return AsymmetricTransition(
      insertion: OpacityTransition()
        .animation(eased(over ? swapIn : swapOut)),
      removal: OpacityTransition()
        .animation(over ? eased(swapIn) : after)
    )
  }

  /// A symbol giving way to another in its place, each in its own ink: the old shrinks away first and the new grows in
  /// once it is gone, in one move, so the ink never turns on its own and the two are never drawn over each other. With
  /// Reduce Motion the two only fade, across each other at once, so the place is never empty.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func symbolSwap(still: Bool) -> some Transition {
    let from = still ? 1 : swapScale
    return AsymmetricTransition(
      insertion: OpacityTransition()
        .combined(with: ScaleTransition(from))
        .animation(still ? reduced : swapComing),
      removal: OpacityTransition()
        .combined(with: ScaleTransition(from))
        .animation(still ? reduced : eased(swapOut))
    )
  }
}
