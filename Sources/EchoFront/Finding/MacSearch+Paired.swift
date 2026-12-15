import EchoLink

extension MacSearch {
  /// Takes in a read of the paired list: the directory lists the paired Macs as they are now, and each takes the name
  /// and icon chosen at its address before it was paired (``MacLooks/adopt(_:)``), so a name given to a Mac nearby
  /// stays once it pairs.
  ///
  /// - Parameters:
  ///   - macs: The paired Macs as read.
  ///   - looks: The names and icons kept.
  /// - Returns: The looks to keep, or nil when they are unchanged, as each write of them saves them.
  package func read(paired macs: [PairedMac], looks: MacLooks) -> MacLooks? {
    paired(macs)
    var adopted = looks
    adopted.adopt(macs)
    return adopted == looks ? nil : adopted
  }
}
