import SwiftUI

/// What shows above a pressed key of the keys row, where the row draws it over everything else of its own, More's tray
/// included: the key's callout, or, over the arrows' joystick, its dial.
struct KeyRowPopup: Equatable {
  /// What it shows.
  enum Kind: Equatable {
    /// The key's glyph and name, as "⌥ Option".
    case callout(KeyRowCap)
    /// The joystick larger, the arrow going lit.
    case dial(lit: KeyRowKey?)

    /// Between the key and the popup: a callout's small lift, or the dial's, clear of the thumb.
    var lift: CGFloat {
      switch self {
      case .callout: KeyRowLayout.lift
      case .dial: KeyRowLayout.dialLift
      }
    }
  }

  /// What it shows.
  let kind: Kind
  /// The key it shows above.
  let anchor: Anchor<CGRect>
}
