import SwiftUI

extension Motion {
  /// The card of the Mac's windows coming and going, as its windows fly: its face, its displays and its faded edges.
  static let windowCard = Animation.smooth(duration: 0.24)
  /// A window's tile between its window in the picture and its place on the card, each a moment after the one before
  /// up to the last a phone shows. A spring with no give, so one turned back halfway takes over from where it is. Set
  /// by eye on film.
  ///
  /// - Parameter turn: Its place among the tiles.
  /// - Returns: The motion.
  static func windowFlight(_ turn: Int) -> Animation {
    .spring(duration: 0.3, bounce: .zero)
      .delay(0.008 * Double(min(turn, 6)))
  }
  /// When the last tile stands, as near as an eye tells: its delay and its spring. Set by eye on film.
  static let windowsStand = Duration.milliseconds(400)
  /// A tile going back to its window as the card closes, the way it came and a little quicker: the ones behind first,
  /// so the front one lands last, on top of them. Set by eye on film.
  ///
  /// - Parameter turn: Its place among the tiles.
  /// - Returns: The motion.
  static func windowReturn(_ turn: Int) -> Animation {
    .spring(duration: 0.3, bounce: .zero)
      .delay(0.008 * Double(6 - min(turn, 6)))
  }
  /// The tiles showing over their windows as they lift off, before the two part.
  static let windowLifts = Animation.easeOut(duration: 0.1)
  /// The tiles going once they lie on their windows again, and not on the way, where they would show as see-through
  /// pictures crossing: the last has some 4 % of its way left as this starts, by the spring's own curve.
  static let windowLands = Animation.easeInOut(duration: 0.14)
    .delay(0.28)
  /// The card's title, the windows' names and the ring, once the tiles are past the title and clear of one another: by
  /// the spring's own curve, a tile has some 4 % of its way left then, less than the room its neighbour's name takes.
  static let windowNames = Animation.easeOut(duration: 0.13)
    .delay(0.235)
  /// Those going as the card closes, before a tile covers its neighbour's name.
  static let windowNamesGo = Animation.easeOut(duration: 0.06)
  /// The tiles of a card changing places, as the Mac names its windows in another order.
  static let windowsReorder = Animation.spring(duration: 0.3, bounce: .zero)
  /// The panel of the Mac's commands growing from the keys as it comes, with no give, as the tiles of the Mac's windows
  /// move. Set by eye on film.
  static let panelGrows = Animation.spring(duration: 0.3, bounce: .zero)
  /// How long after a page came what it opens next is drawn unseen (``Rehearsal``): past the page's own coming, and
  /// before most people have found the button. Not measured.
  static let rehearsesAfter = Duration.milliseconds(600)
  /// The words that say a Mac named no windows, once its answer would long have come: it takes well under a second on
  /// any link a picture comes over. Not measured.
  static let lateWords = strong(crossFade)
    .delay(2)
}
