import SwiftUI

extension Motion {
  /// The card of the Mac's windows coming up out of the keys and going back into them, by its whole height: with no
  /// give, as it is large. A spring takes over from wherever the last move stood. Set by eye on film.
  static let windowsCard = Animation.spring(duration: 0.38, bounce: .zero)
  /// How long after a page came what it opens next is drawn unseen (``Rehearsal``): past the page's own coming, and
  /// before most people have found the button. Not measured.
  static let rehearsesAfter = Duration.milliseconds(600)
  /// The words that say a Mac named no windows, once its answer would long have come: it takes well under a second on
  /// any link a picture comes over. Not measured.
  static let lateWords = strong(crossFade)
    .delay(2)
}
