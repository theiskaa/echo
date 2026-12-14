import SwiftUI

/// What shows above a pressed key of the keys row, where the row draws it over everything else of its own, the panel
/// of the Mac's commands included: the key's callout, or, over the arrows' joystick, its dial.
struct KeyRowPopup: Equatable {
  /// What it shows.
  enum Kind: Equatable {
    /// The key's glyph and name, as "⌥ Option".
    case callout(KeyRowCap)
    /// The joystick larger, the arrow going lit and its knob where the finger has it.
    case dial(lit: KeyRowKey?, knob: CGSize?)
  }

  /// What it shows.
  let kind: Kind
  /// The key it shows above.
  let anchor: Anchor<CGRect>
}
