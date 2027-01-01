import SwiftUI

extension Motion {
  /// A card on the keys, the Mac's windows or its commands, sliding out of them and back in: a spring with
  /// no give, so one turned round halfway takes over from where it is. Set by eye on film.
  static let windowCard = Animation.spring(duration: 0.34, bounce: .zero)
  /// When the card stands, as near as an eye tells: by the spring's own curve it has some 0.4 % of its way left then.
  static let windowCardStands = Duration.milliseconds(420)
  /// The tiles of a card changing places, as the Mac names its windows in another order.
  static let windowsReorder = Animation.spring(duration: 0.3, bounce: .zero)
  /// The words that say a Mac named no windows, once its answer would long have come: it takes well under a second on
  /// any link a picture comes over. Not measured.
  static let lateWords = strong(crossFade)
    .delay(2)
}
