import EchoLink

extension MacSearch {
  /// Whether a look has heard the Mac of a visit nothing answered since that visit ended (``ended(_:)``), so the visit
  /// says no more of where the Mac stands.
  ///
  /// - Parameters:
  ///   - visit: The visit as it shows.
  ///   - listed: The Macs listed.
  /// - Returns: Whether its Mac was heard again.
  package func isHeardAgain(_ visit: VisitShown, in listed: [ListedMac]) -> Bool {
    guard visit.unanswered, let address = visit.listed(in: listed)?.address else {
      return false
    }
    return directory.isHeard(at: address)
  }
}
