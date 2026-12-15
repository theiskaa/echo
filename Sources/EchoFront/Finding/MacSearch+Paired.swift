import EchoLink

extension MacSearch {
  /// Takes in a read of the paired list: the directory lists the paired Macs as they are now and, where the front end
  /// `adopts`, each takes the name and icon chosen at its address before it was paired (``MacLooks/adopt(_:)``).
  ///
  /// - Parameters:
  ///   - macs: The paired Macs as read.
  ///   - looks: The names and icons kept.
  ///   - adopts: Whether a name chosen at an address goes to the Mac paired there.
  /// - Returns: The looks to keep, or nil when they are unchanged, as each write of them saves them.
  package func read(paired macs: [PairedMac], looks: MacLooks, adopts: Bool) -> MacLooks? {
    paired(macs)
    guard adopts else {
      return nil
    }
    var adopted = looks
    adopted.adopt(macs)
    return adopted == looks ? nil : adopted
  }
}
