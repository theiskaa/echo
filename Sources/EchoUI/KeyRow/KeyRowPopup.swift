import SwiftUI

/// What shows above a pressed key of the keys row, where the row draws it over everything else of its own, More's tray
/// included: the key's callout, or, over the arrow pad, its dial.
struct KeyRowPopup: Equatable {
  /// What it shows.
  enum Kind: Equatable {
    /// The key's glyph and name, as "⌥ Option".
    case callout(KeyRowCap)
    /// The four arrows, the one going lit.
    case dial(lit: KeyRowKey?)
  }

  /// What it shows.
  let kind: Kind
  /// The key it shows above.
  let anchor: Anchor<CGRect>
}
