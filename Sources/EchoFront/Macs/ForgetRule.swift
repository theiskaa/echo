import EchoLink

/// What forgetting a paired Mac clears of what is kept for it here, and when: whatever its key, or the address it was
/// kept by before it was paired, holds. ``SharedPreferences/forget(_:)`` clears what every front end keeps, and each
/// front end what it alone does. Pure.
package enum ForgetRule {
  /// Every key anything about `mac` may be kept by: its ``PairedMac/choiceID``, then the address it was opened at.
  ///
  /// - Parameter mac: The Mac.
  /// - Returns: The keys.
  package static func keys(of mac: PairedMac) -> [String] {
    [mac.choiceID, mac.address].compactMap(\.self)
  }

  /// Whether a Mac one way of pairing was forgotten for is paired neither way now, so what is kept for it goes: a
  /// Mac another may both open and be let in by stays paired the other way.
  ///
  /// - Parameters:
  ///   - mac: The Mac as it was before the Forget.
  ///   - paired: The paired Macs as read after it.
  /// - Returns: Whether it is gone.
  package static func isGone(_ mac: PairedMac, from paired: [PairedMac]) -> Bool {
    !paired.contains { $0.key == mac.key }
  }

  /// Whether forgetting `mac` ends the visit first: it does while a visit to it is under way.
  ///
  /// - Parameters:
  ///   - mac: The Mac to forget, as listed.
  ///   - visit: The visit, if any.
  /// - Returns: Whether the visit ends.
  package static func endsVisit(_ mac: ListedMac, visit: VisitShown?) -> Bool {
    guard let visit, !visit.ended else {
      return false
    }
    return visit.visits(mac)
  }
}
