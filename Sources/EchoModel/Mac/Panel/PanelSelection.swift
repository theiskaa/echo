/// What the panel's keyboard lands on: the Macs that can be opened, then the panel's last rows in their order
/// (``PanelState/menu``), wrapping at either end, one row lit at a time as in a menu.
public enum PanelSelection {
  /// The rows the keyboard can land on, in order.
  ///
  /// - Parameters:
  ///   - macs: The panel's Macs.
  ///   - menu: The panel's last rows.
  /// - Returns: The Macs that can be opened, then the menu's rows.
  public static func rows(_ macs: [PanelMac], menu: [PanelMenuEntry]) -> [PanelRow] {
    macs.filter(\.canOpen)
      .map { PanelRow.mac($0.choiceID) } + menu.map(\.row)
  }

  /// The row after `current`, `step` rows on.
  ///
  /// - Parameters:
  ///   - current: The lit row, if any.
  ///   - step: 1 down, -1 up.
  ///   - rows: The rows the keyboard can land on.
  /// - Returns: The row to light.
  public static func next(after current: PanelRow?, step: Int, in rows: [PanelRow]) -> PanelRow? {
    guard !rows.isEmpty else {
      return nil
    }
    guard let index = current.flatMap({ rows.firstIndex(of: $0) }) else {
      return step > 0 ? rows.first : rows.last
    }
    return rows[(index + step + rows.count) % rows.count]
  }

  /// What Return does on the lit row: opens its Mac, or does what its entry of the menu does; nothing on a Mac that
  /// can't be opened, or on an entry the menu no longer has.
  ///
  /// - Parameters:
  ///   - row: The lit row, if any.
  ///   - macs: The panel's Macs.
  ///   - menu: The panel's last rows.
  /// - Returns: The event, or nil.
  public static func event(for row: PanelRow?, in macs: [PanelMac], menu: [PanelMenuEntry]) -> PanelEvent? {
    switch row {
    case .mac(let choiceID):
      macs.first { $0.choiceID == choiceID && $0.canOpen }
        .map { .open(id: $0.id) }
    case let row?:
      menu.first { $0.row == row }?
        .event
    case nil:
      nil
    }
  }
}
