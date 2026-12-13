import SwiftUI

/// What a settings icon is drawn as, wherever Settings shows one: a lit glass square from its top colour to its foot
/// colour with the symbol in white, as the system's own Settings draws its icons; or Echo's app icon in miniature, the
/// mark on its white tile. ``IconTile`` draws either.
enum TileLook: Equatable {
  case glass(top: Color, foot: Color)
  case appIcon

  /// A setting's row inside a page: one quiet grey for every row, so colour is kept for the sections.
  static let row = TileLook.glass(top: Palette.tileRowTop, foot: Palette.tileRowFoot)
}
