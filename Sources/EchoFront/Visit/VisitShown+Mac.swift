import EchoLink

extension VisitShown {
  /// Whether `mac` is the Mac visited: by its key, wherever a look finds it, when both keys are known, so another Mac
  /// found later at the same address is never taken for it; by its address only while either key is unknown, as for a
  /// Mac paired during the visit, whose key the visit began without. A name typed is the Mac's whatever its case.
  ///
  /// - Parameter mac: A Mac listed.
  /// - Returns: Whether it is the one visited.
  package func visits(_ mac: ListedMac) -> Bool {
    if mac.pairedKey != nil, knowsKey {
      return mac.choiceID == choiceID
    }
    return mac.choiceID == choiceID || mac.id.lowercased() == address.lowercased()
  }

  // Whether the visit knows the Mac's key: its id is the key's, not the address it was opened at.
  private var knowsKey: Bool {
    choiceID != ListedMac.choiceID(key: nil, address: address)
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

  /// The row of the Mac opened at an address: the visited Mac's (``row(in:)``) while that is where the visit goes, as
  /// a look may list it at another, and else the one at that address.
  ///
  /// - Parameters:
  ///   - opened: The address the Mac was opened at.
  ///   - macs: The Macs listed.
  /// - Returns: The row's id.
  package func row(opened: String, in macs: [ListedMac]) -> String {
    opened == address ? row(in: macs) : opened
  }
}
