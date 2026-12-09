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

  /// The visited Mac's row, found by what stays the same as a look finds it at another address; its address while no
  /// row lists it.
  ///
  /// - Parameter macs: The Macs listed.
  /// - Returns: The row's id.
  package func row(in macs: [ListedMac]) -> String {
    macs.first(where: visits)?.id ?? address
  }
}
