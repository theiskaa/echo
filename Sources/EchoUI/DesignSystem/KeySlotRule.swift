/// Where Take Control, the keys row and the strip of typed text stand at the foot of the picture's room. A visit the
/// person may control keeps the keys row's place under the bar whether they watch or control and whether the row
/// shows, so Take Control, Watch, and the row going for a hardware keyboard or with Never move nothing of the picture:
/// the watching bar stands in the place, or the row, or nothing. Where the trackpad stands under the picture it holds
/// Take Control, and the place is the row's alone, which shows alike watching and controlling there. Beside the rail,
/// which holds the keys and Take Control, the place is the row's while Echo's keyboard brings the row to the foot.
/// Take Control stands in exactly one place whenever it is offered. The strip stands in the place while it is empty,
/// and over it otherwise. Pure.
enum KeySlotRule {
  /// Where each stands.
  ///
  /// - Parameters:
  ///   - keys: Whether the keys row is wanted over the picture, as its state is given.
  ///   - watching: Whether the person watches a Mac that lets this device control it, with Take Control at hand.
  ///   - controlling: Whether the person controls the Mac, also while control comes back with a paused picture.
  ///   - underBar: Whether the picture stands under the bar rather than beside the rail.
  ///   - keyboardUp: Whether Echo's keyboard is up, which brings the keys from the rail to the picture's foot.
  ///   - deck: Whether the trackpad stands under the picture (``PictureRoom/hasDeck(display:)``).
  /// - Returns: Where each stands.
  static func slot(
    keys: Bool,
    watching: Bool,
    controlling: Bool,
    underBar: Bool,
    keyboardUp: Bool,
    deck: Bool
  ) -> KeySlot {
    let row = keys && (underBar || keyboardUp)
    let stands = row || (watching || controlling) && underBar && !deck
    let take: KeySlot.Take? =
      switch (watching, underBar, deck) {
      case (false, _, _): nil
      case (true, false, _): .rail
      case (true, true, true): .deck
      case (true, true, false): .slot
      }
    let empty = stands && !row && take != .slot
    return KeySlot(take: take, stands: stands, row: row, empty: empty, stripOver: !empty)
  }
}
