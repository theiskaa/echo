import SwiftUI

/// What shows above a pressed key of the keys row, where the row draws it over everything else of its own, the panel
/// of the Mac's commands included: the key's callout, or, over the arrows' joystick, its dial.
struct KeyRowPopup: Equatable {
  /// What it shows.
  enum Kind: Equatable {
    /// The key's glyph and name, as "⌥ Option".
    case callout(KeyRowCap)
    /// The arrows' dial: the arrow going lit, blinking as the count of arrows gone moves on, and its knob where the
    /// finger has it; going once the finger lifted.
    case dial(lit: KeyRowKey?, count: Int, knob: CGSize?, leaves: Bool)
  }

  /// What it shows.
  let kind: Kind
  /// The key it belongs to, which tells it from the others as they come and go.
  var key: KeyRowKey {
    switch kind {
    case .callout(let cap): cap.key
    case .dial: .arrows
    }
  }
  /// The key it shows above.
  let anchor: Anchor<CGRect>
}
