import EchoFront
import EchoLink

nonisolated extension VisitShown {
  /// Whether the person stepped aside from this visit: they chose Add a Device or another Mac's page while it was under
  /// way, so that page shows in its place and the visit goes on behind it, its picture kept, its row still saying it
  /// is open. Only while its Mac has a row to come back by, and the choice is still not that row.
  ///
  /// - Parameters:
  ///   - aside: The opening of the visit the person last stepped aside from, if any.
  ///   - chosen: The row the person chose.
  ///   - visited: This visit's Mac as listed (``listed(in:)``); nil while no row lists it.
  ///   - macs: The Macs listed.
  ///   - hasPaired: Whether this device has paired with a Mac.
  /// - Returns: Whether this visit gives the window to the page chosen.
  func isSteppedAside(
    _ aside: Int?,
    chosen: Chosen?,
    visited: ListedMac?,
    in macs: [ListedMac],
    hasPaired: Bool
  ) -> Bool {
    guard aside == opening, !ended, let mac = visited,
      let page = Chosen.page(chosen, in: macs, hasPaired: hasPaired)
    else {
      return false
    }
    return page != .mac(mac.id)
  }
}
