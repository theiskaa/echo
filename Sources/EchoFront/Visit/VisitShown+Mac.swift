import EchoLink

extension VisitShown {
  /// Whether `mac` is the Mac visited: by what stays the same wherever a look finds it, or by its address, as for a
  /// Mac paired during the visit, whose key the visit began without.
  ///
  /// - Parameter mac: A Mac listed.
  /// - Returns: Whether it is the one visited.
  package func visits(_ mac: ListedMac) -> Bool {
    mac.choiceID == choiceID || mac.id == address
  }

  /// The visited Mac as listed, found by what stays the same as a look finds it at another address.
  ///
  /// - Parameter macs: The Macs listed.
  /// - Returns: The Mac; nil while no row lists it.
  package func listed(in macs: [ListedMac]) -> ListedMac? {
    macs.first(where: visits)
  }

  /// The visited Mac's row, found by what stays the same as a look finds it at another address; its address while no
  /// row lists it.
  ///
  /// - Parameter macs: The Macs listed.
  /// - Returns: The row's id.
  package func row(in macs: [ListedMac]) -> String {
    row(of: listed(in: macs))
  }

  /// The visited Mac's row, once found as listed (``listed(in:)``): its id, or the visit's address while no row lists
  /// it.
  ///
  /// - Parameter mac: The visited Mac as listed, if a row lists it.
  /// - Returns: The row's id.
  package func row(of mac: ListedMac?) -> String {
    mac?.id ?? address
  }
}
