/// Which of the keys row's cards a pane of glass is, so the glass that stands in the row's place while the person
/// watches turns into the card it shares a name with, and the other cards come out of it.
enum KeyRowGlassID: Hashable {
  /// The left card.
  case left
  /// The middle, still or scrolling.
  case middle
  /// The right card.
  case right
  /// The on-screen keyboard's circle at the row's far end.
  case circle
}
