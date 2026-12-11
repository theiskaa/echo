import EchoFront
import EchoLink

nonisolated extension VisitShown {
  /// Whether the person stepped aside from this visit: they chose Add a Mac or another Mac's page while it was under
  /// way, so that page shows in its place and the visit goes on behind it, its picture kept, its row still saying it
  /// is open. Only while its Mac has a row to come back by, and the choice is still not that row.
  ///
  /// - Parameters:
  ///   - aside: The serial of the visit the person last stepped aside from, if any.
  ///   - chosen: The row the person chose.
  ///   - macs: The Macs listed.
  /// - Returns: Whether this visit gives the window to the page chosen.
  func isSteppedAside(_ aside: Int?, chosen: Chosen?, in macs: [ListedMac]) -> Bool {
    guard aside == serial, !ended, let mac = macs.first(where: visits) else {
      return false
    }
    return Chosen.row(chosen, in: macs) != .mac(mac.id)
  }
}
