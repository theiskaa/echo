import EchoFront
import EchoLink
import EchoUI

nonisolated extension Chosen {
  /// The row whose page shows: the row chosen (``row(_:in:)``), but before the first pairing only one the person chose,
  /// as a Mac merely found is in the welcome.
  ///
  /// - Parameters:
  ///   - chosen: The person's choice.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: The row; nil where the welcome shows.
  static func page(_ chosen: Chosen?, in macs: [ListedMac], hasPaired: Bool) -> SidebarItem? {
    let choices = hasPaired ? macs : macs.filter { chosen == .mac(choiceID: $0.choiceID) }
    return row(chosen, in: choices)
  }
}
