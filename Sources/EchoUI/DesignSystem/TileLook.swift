import SwiftUI

/// The colours of a settings icon, wherever one shows: a lit glass square from its top colour to its foot colour, as
/// the system's own Settings draws its icons. ``IconTile`` draws it.
struct TileLook: Equatable {
  let top: Color
  let foot: Color
}
