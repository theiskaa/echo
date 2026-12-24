/// Where Take Control, the keys row and the strip of typed text stand at the foot of the picture's room. Under the bar
/// the keys row's place always stands, whether the person watches or controls, whether Take Control is at hand yet and
/// whether the row shows, so Take Control, Watch, the watching bar coming or going and the row going for a hardware
/// keyboard or with Never move nothing of the picture: the watching bar stands in the place, or the row, or nothing.
/// Where the trackpad stands under the picture, the place stands with the row: Take Control in it opens into the keys,
/// and where the person has no row, the pad holds Take Control and stands to the room's foot. Beside the rail, which
/// holds the keys and Take Control, the place is the row's while Echo's keyboard brings the row to the foot. Take
/// Control stands in exactly one place whenever it is offered. The strip stands in the place while it is empty, and
/// over it otherwise. Pure.
enum KeySlotRule {
  /// Where each stands.
  ///
  /// - Parameters:
  ///   - keys: Whether the keys row shows over the picture, or while watching, will once control is taken.
  ///   - watching: Whether the person watches a Mac that lets this device control it, with Take Control at hand.
  ///   - underBar: Whether the picture stands under the bar rather than beside the rail.
  ///   - keyboardUp: Whether Echo's keyboard is up, which brings the keys from the rail to the picture's foot.
  ///   - deck: Whether the trackpad stands under the picture (``PictureRoom/hasDeck(display:)``).
  /// - Returns: Where each stands.
  static func slot(
    keys: Bool,
    watching: Bool,
    underBar: Bool,
    keyboardUp: Bool,
    deck: Bool
  ) -> KeySlot {
    let row = keys && (underBar || keyboardUp && !watching)
    let stands = row || underBar && !deck
    let take: KeySlot.Take? =
      switch (watching, underBar, deck) {
      case (false, _, _): nil
      case (true, false, _): .rail
      case (true, true, true): keys ? .slot : .deck
      case (true, true, false): .slot
      }
    let empty = stands && !row && take != .slot
    return KeySlot(
      take: take,
      stands: stands,
      keys: keys && !watching ? (row ? .row : .rail) : nil,
      stripOver: !empty,
      watchedPad: watching ? underBar && deck : nil
    )
  }
}
