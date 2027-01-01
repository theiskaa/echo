import SwiftUI

/// Carries what a card of the keys holds along with the card's glass as a talk begins and ends (``TalkCard``), on the
/// spring the glass moves on, so neither gets ahead of the other.
struct TalkRide: ViewModifier {
  /// How far it stands from its own place.
  let by: CGSize
  /// Whether the person talks, which moves it.
  let talks: Bool
  /// Whether the person asked for less motion, and it is where it goes at once.
  let still: Bool

  func body(content: Content) -> some View {
    content
      // What comes in on the way starts from where the card is by then, not from where it ends.
      .geometryGroup()
      .offset(by)
      .animation(still ? nil : Motion.rowMorph, value: talks)
  }
}
