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
  /// Where the keys stand; nil while none show, as while the person watches or uses a hardware keyboard.
  var keys: KeysHome?
  /// Whether the strip of typed text takes room over the place, rather than standing in it while the place stands with
  /// nothing in it, as while controlling with the row away, or watching with no Take Control at hand.
  var stripOver: Bool
  /// While the person watches a Mac they may control, whether the trackpad stands under the picture, saying their
  /// touches stay here; nil otherwise, as while they control.
  var watchedPad: Bool?

  /// Whether the keys row shows in that place.
  var row: Bool {
    keys == .row
  }

  /// Whether a finger where Take Control stands may be the trackpad's once the button goes, as the second tap of a
  /// quick two on it is: on the pad, and in the keys row's place with no pad under the picture, where in Trackpad mode
  /// the picture itself is the pad (``PicturePad``), with the room around it.
  var takesOnPad: Bool {
    take == .deck || take == .slot && watchedPad == false
  }
}
