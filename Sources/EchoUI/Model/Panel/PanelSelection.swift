/// What the panel's keyboard lands on: the Macs that can be opened, then Pair iPhone or iPad… where it shows,
/// Settings… and Quit, wrapping at either end, one row lit at a time as in a menu.
public enum PanelSelection {
  /// The rows the keyboard can land on, in order.
  ///
  /// - Parameters:
  ///   - macs: The panel's Macs.
  ///   - pairs: Whether Pair iPhone or iPad… shows.
  /// - Returns: The Macs that can be opened, then the menu's rows.
  public static func rows(_ macs: [PanelMac], pairs: Bool) -> [PanelRow] {
    macs.filter(\.canOpen)
      .map { PanelRow.mac($0.id) } + (pairs ? [.pairCode] : []) + [.settings, .checkUpdates, .quit]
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

  /// What Return does on the lit row: opens its Mac, the code to pair, or Settings, or quits; nothing on a Mac that
  /// can't be opened.
  ///
  /// - Parameters:
  ///   - row: The lit row, if any.
  ///   - macs: The panel's Macs.
  /// - Returns: The event, or nil.
  public static func event(for row: PanelRow?, in macs: [PanelMac]) -> PanelEvent? {
    let openable = rows(macs, pairs: false)
    return switch row {
    case .pairCode:
      .pairCode
    case .settings:
      .settings
    case .checkUpdates:
      .checkUpdates
    case .quit:
      .quit
    case .mac(let id) where openable.contains(.mac(id)):
      .open(id: id)
    case .mac, nil:
      nil
    }
  }
}
