import EchoLink

extension MacSearch {
  /// The Mac of a visit nothing answered, once a look has heard it since that visit ended (``ended(_:)``): from then on
  /// the visit says no more of where the Mac stands.
  ///
  /// - Parameter visit: The visit as it shows.
  /// - Returns: The Mac as listed; nil until it is heard, and for a visit that goes on or ended otherwise.
  package func heardAgain(_ visit: VisitShown) -> ListedMac? {
    guard visit.unanswered, let mac = visit.listed(in: directory.listed), let address = mac.address,
      directory.isHeard(at: address)
    else {
      return nil
    }
    return mac
  }
}
