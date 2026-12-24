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
  /// the corner card is under it alone, as far as that note would rise (``CornerCardLayout/overCard(top:)``).
  ///
  /// - Parameter cardTop: How far above the picture's foot the corner card's top stands; nil where it isn't measured.
  /// - Returns: The distance.
  func controlNoteFoot(cardTop: CGFloat?) -> CGFloat {
    guard note == nil else {
      return Spacing.s
    }
    return noteRaised ? CornerCardLayout.overCard(top: cardTop) : MainLayout.hintBottom
  }

  /// Whether the stats give way to the words at the picture's foot, where a small picture has no room for both: to the
  /// note of control and a note on what just happened, which soon go. A note that stands for as long as it is true, as
  /// that the Mac may only be watched or that the device is hot, gives way to the stats, which the person asked for.
  ///
  /// - Parameter showsControlNote: Whether the note of how to let go of control shows now.
  /// - Returns: Whether the stats give way, rather than the words.
  func statsGiveWay(showsControlNote: Bool) -> Bool {
    showsControlNote || canControl && !noteSaysHeat
  }
}
