import SwiftUI

/// Whether the keys row's place stands at the foot of the picture's room, which the picture's room then ends above. A
/// visit the person may control keeps the place under the bar whether they watch or control and whether the row shows,
/// so Take Control, Watch, and the row going for a hardware keyboard or with Never move nothing of the picture: the
/// watching bar stands in the place, or the row, or nothing. Where the trackpad stands under the picture it holds
/// Take Control, and the place is the row's alone, which shows alike watching and controlling there. Beside the rail,
/// which holds the keys and Take Control, the place is the row's while Echo's keyboard brings the row to the foot.
/// Pure.
enum KeySlotRule {
  /// Whether the place stands.
  ///
  /// - Parameters:
  ///   - row: Whether the keys row shows at the picture's foot.
  ///   - controllable: Whether the visit is one the person may control: watching it with Take Control at hand, or
  ///     controlling it, also while control comes back with a paused picture.
  ///   - underBar: Whether the picture stands under the bar rather than beside the rail.
  ///   - deck: Whether the trackpad stands under the picture (``PictureRoom/hasDeck(display:)``).
  /// - Returns: Whether it does.
  static func stands(row: Bool, controllable: Bool, underBar: Bool, deck: Bool) -> Bool {
    row || controllable && underBar && !deck
  }
}
