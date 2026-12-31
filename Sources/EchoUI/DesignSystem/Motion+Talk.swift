import SwiftUI

extension Motion {
  /// The meter's bars moving on as the next tenth of a second is heard: evenly and as long as that sound, so they
  /// travel without a stop while the microphone is open.
  static let meterStep = Animation.linear(duration: 0.1)
  /// What a card of the keys row held going as its glass begins to move, and what it holds next coming once the glass
  /// is most of the way there (``rowMorph``), so no key stands past its edge. Set by eye on film, not measured.
  static let cardEmpties = strong(0.1)
  static let cardFills = strong(0.3)
    .delay(0.12)
  /// Getting ready melting into listening, about as calmly as the card came; and the last of them going as the first
  /// word comes, over before that word is in. Set by eye on film, not measured.
  static let promptChange = strong(0.35)
  static let promptOut = Animation.easeOut(duration: 0.06)
  /// A word coming in letter by letter, short enough to be over about as the next is heard. Set by eye, not measured.
  static let wordIn = Animation.easeOut(duration: 0.2)
}
