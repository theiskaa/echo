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
  /// alone there, a small gap once a note of the visit stands under it, which rises over the card itself, and while
  /// the corner card is under it alone, a gap over the card's top where the card is measured, else the small gap it
  /// always had on a Mac.
  ///
  /// - Parameter cardTop: How far above the picture's foot the corner card's top stands; nil where it isn't measured.
  /// - Returns: The distance.
  func controlNoteFoot(cardTop: CGFloat?) -> CGFloat {
    guard note == nil else {
      return Spacing.s
    }
    guard noteRaised else {
      return MainLayout.hintBottom
    }
    return cardTop.map { CornerCardLayout.overCard(top: $0) } ?? Spacing.s
  }
}
