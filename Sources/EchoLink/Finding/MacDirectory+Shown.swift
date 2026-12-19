extension MacDirectory {
  /// Where a paired Mac this one opens is said to be reached, as a person reads it: an address a look found it at
  /// whose answer had its key, else the address it was opened at. Never an address that only shares its name or
  /// answered with another key, and never one of the routes it told, which are never shown.
  ///
  /// - Parameter mac: The paired Mac.
  /// - Returns: The address; nil for a Mac this one doesn't open.
  public func shownAddress(of mac: PairedMac) -> String? {
    guard let address = mac.address else {
      return nil
    }
    let verified = found.map(\.address)
      .first { found in
        key(at: found) == mac.key && !mac.routes.contains { $0.matches(found) }
      }
    return verified ?? address
  }
}
