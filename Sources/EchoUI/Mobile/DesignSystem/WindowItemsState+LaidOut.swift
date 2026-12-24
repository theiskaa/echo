extension WindowItemsState {
  /// The items as the page lays the visit out, so Actions is in one place: not in the menu where it stands beside Take
  /// Control, in the keys row's place or at the foot of the rail, and in it where the rail's All Keys has taken its
  /// place, while More has the shortcut keys in.
  ///
  /// - Parameters:
  ///   - slot: Where Take Control and the keys stand.
  ///   - rail: The keys as the rail beside the picture has them; nil where it has none.
  /// - Returns: The items.
  func laidOut(_ slot: KeySlot, rail: KeyRowState?) -> WindowItemsState {
    var items = self
    if slot.take == .slot || slot.take == .rail {
      items.paletteInMenu = false
    }
    if let rail, rail.swapped, rail.left.first == .palette {
      items.paletteInMenu = true
    }
    return items
  }
}
