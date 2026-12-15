import SwiftUI

extension ViewerChromeState {
  /// Whether the ring of control shows round the picture: while the person controls the Mac, where the picture's
  /// place draws the ring at all.
  ///
  /// - Parameter drawn: Whether the place draws the ring.
  /// - Returns: Whether it shows.
  func showsRing(drawn: Bool) -> Bool {
    drawn && mode == .controlling
  }

  /// How far under the note of how to let go of control the next thing stands: the picture's foot while the note is
  /// alone there, the corner card's top and a gap while that is under it alone, and a small gap once a note of the
  /// visit stands under it, which rises over the card itself.
  ///
  /// - Parameter overCard: How far above the picture's foot a note over the corner card stands.
  /// - Returns: The distance.
  func controlNoteFoot(overCard: CGFloat) -> CGFloat {
    guard note == nil else {
      return Spacing.s
    }
    return noteRaised ? overCard : MainLayout.hintBottom
  }
}
