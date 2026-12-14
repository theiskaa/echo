import SwiftUI

extension Motion {
  /// How long the keys row's middle takes to swap the person's keys for the shortcut keys, or back, in seconds: one
  /// quick move, done before a second tap can come.
  static let keysSwapDuration = 0.18
  /// How far a page of the middle's keys rises as it swaps: the leaving keys up and out, the coming keys up from
  /// under, a hint of travel that stays inside the card.
  static let keysSwapRise: CGFloat = 8

  /// The middle's keys swapping, and More's fill turning on or off with them, as one move on the strong curve.
  static var keysSwap: Animation {
    strong(keysSwapDuration)
  }

  /// A page of the middle's keys giving way to the other in its place: the two cross-fade together, the leaving page
  /// rising out as the coming one rises in, so the swap reads as the keys turning over and never as a gap. With Reduce
  /// Motion they only cross-fade.
  ///
  /// - Parameter still: Whether Reduce Motion is on.
  /// - Returns: The transition.
  @MainActor static func keysSwapPage(still: Bool) -> some Transition {
    let rise = still ? .zero : keysSwapRise
    return AsymmetricTransition(
      insertion: OpacityTransition()
        .combined(with: OffsetTransition(CGSize(width: .zero, height: rise))),
      removal: OpacityTransition()
        .combined(with: OffsetTransition(CGSize(width: .zero, height: -rise)))
    )
  }
}
