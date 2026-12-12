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
  /// alone there, and a small gap once a note of the visit stands under it or the notes have risen over the corner
  /// card.
  var controlNoteFoot: CGFloat {
    note == nil && !noteRaised ? MainLayout.hintBottom : Spacing.s
  }
}
