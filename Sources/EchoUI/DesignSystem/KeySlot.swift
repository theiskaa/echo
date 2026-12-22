/// Where Take Control, the keys and the strip of typed text stand at the picture's foot, as ``KeySlotRule`` decides
/// once for the page, the rail and the picture's card. Pure.
struct KeySlot: Equatable, Sendable {
  /// Where Take Control stands while the person watches a Mac they may control.
  enum Take: Equatable, Sendable {
    /// In the keys row's place under the picture, as the watching bar.
    case slot
    /// On the trackpad under the picture, where no keys row shows.
    case deck
    /// At the foot of the keys' rail beside the picture.
    case rail
  }

  /// Where Take Control stands; nil while it isn't offered, as while controlling or for a Mac that lets this device
  /// only watch.
  var take: Take?
  /// Whether the keys row's place stands at the foot of the picture's room, which the picture's room ends above.
  var stands: Bool
  /// Whether the keys row shows in that place.
  var row: Bool
  /// Whether the strip of typed text takes room over the place, rather than standing in it while the place stands with
  /// nothing in it, as while controlling with the row away, or watching with no Take Control at hand.
  var stripOver: Bool
  /// While the person watches a Mac they may control, whether the trackpad stands under the picture, saying their
  /// touches stay here; nil otherwise, as while they control.
  var watchedPad: Bool?
}
