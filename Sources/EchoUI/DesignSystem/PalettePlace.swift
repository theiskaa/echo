/// Where the command palette stands, by the window's room: a sheet from the foot while the window is one column wide,
/// as on a phone, and otherwise a card in the middle near the top, over a dimmed window, as on an iPad or an open Duo.
/// Pure.
enum PalettePlace: Equatable {
  /// A sheet from the foot, with its title and Done.
  case sheet
  /// A card in the middle, its search field at its top and the keyboard's hints at its foot.
  case card

  /// Where it stands in a window.
  ///
  /// - Parameter oneColumn: Whether the window is one column wide.
  init(oneColumn: Bool) {
    self = oneColumn ? .sheet : .card
  }
}
