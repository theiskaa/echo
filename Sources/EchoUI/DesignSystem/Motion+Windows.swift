import SwiftUI

extension Motion {
  /// The card of the Mac's windows coming and going: its face, its title and the names, as its windows fly.
  static let windowCard = Animation.smooth(duration: 0.3)
  /// A window's tile between its window in the picture and its place on the card, each a moment after the one before
  /// up to the last a phone shows. A spring with no give, so one turned back halfway takes over from where it is. Set
  /// by eye on film.
  ///
  /// - Parameter turn: Its place among the tiles.
  /// - Returns: The motion.
  static func windowFlight(_ turn: Int) -> Animation {
    .spring(duration: 0.46, bounce: .zero)
      .delay(0.018 * Double(min(turn, 6)))
  }
  /// A tile showing over its window as it lifts off, before the two part, and going once it is most of the way back.
  static let windowLifts = Animation.easeOut(duration: 0.1)
  static let windowLands = Animation.easeIn(duration: 0.14)
    .delay(0.26)
  /// The windows' names and the ring, once their tiles are clear of one another.
  static let windowNames = Animation.easeOut(duration: 0.2)
    .delay(0.28)
  /// How long after a page came what it opens next is drawn unseen (``Rehearsal``): past the page's own coming, and
  /// before most people have found the button. Not measured.
  static let rehearsesAfter = Duration.milliseconds(600)
  /// The words that say a Mac named no windows, once its answer would long have come: it takes well under a second on
  /// any link a picture comes over. Not measured.
  static let lateWords = strong(crossFade)
    .delay(2)
}
