import SwiftUI

extension Motion {
  /// The meter's bars moving on as the next tenth of a second is heard: evenly and as long as that sound, so they
  /// travel without a stop while the microphone is open.
  static let meterStep = Animation.linear(duration: 0.1)
  /// What a card of the keys row held going as its glass begins to move, and what it holds next coming once the glass
  /// is most of the way there (``rowMorph``), so no key stands past its edge. Set by eye on film, not measured.
  static let cardEmpties = strong(0.1)
  static let cardFills = strong(0.3)
    .delay(0.08)
  /// Getting ready melting into listening, about as calmly as the card came; and the last of them going as the first
  /// word comes, over before that word is in. Set by eye on film, not measured.
  static let promptChange = strong(0.35)
  static let promptOut = Animation.easeOut(duration: 0.06)
  /// What the person says, which goes before the strip its words may go to comes (``stripComes(said:)``).
  @MainActor static var talkWords: some Transition {
    AsymmetricTransition(
      insertion: OpacityTransition(),
      removal: OpacityTransition()
        .animation(swapGoing)
    )
  }
  /// The strip of typed text coming and going on the change's own curve, or, with words just said to fix in it, once
  /// the talk that heard them is gone, so nobody sees the words twice.
  ///
  /// - Parameter said: Whether its words were said.
  /// - Returns: The transition.
  @MainActor static func stripComes(said: Bool) -> AnyTransition {
    let fade = OpacityTransition()
    guard said else {
      return AnyTransition(fade)
    }
    return AnyTransition(AsymmetricTransition(insertion: fade.animation(swapComing), removal: fade))
  }
  /// A word coming in letter by letter, short enough to be over about as the next is heard. Set by eye, not measured.
  static let wordIn = Animation.easeOut(duration: 0.2)
}
