/// What the paired-list store goes by once it read the list: the Macs, the serial they stand at, and whether a change
/// may be saved on them.
struct ListStanding: Equatable {
  /// The Macs: the list read, else none.
  let list: PairedMacs
  /// The serial the list stands at, to tell when another copy of Echo has saved since; nil while that can't be said.
  let serial: UInt64?
  /// Whether the list is the newest saved, so a change may be saved on it.
  let isNewest: Bool

  /// What a read leaves the store going by.
  ///
  /// - Parameters:
  ///   - start: What the read chose; a list at the serial it stands at now, saved again or as read.
  ///   - latest: The newest serial saved, as read before the copies.
  ///   - lossStands: Whether a list lost is the loss said at launch, which no list has replaced since. One that
  ///     stands may be saved over, as the person heard of it; one found since is said at the next launch, and nothing
  ///     is saved over it until a read finds a list it can trust.
  init(start: ListChoice.Start, latest: UInt64?, lossStands: Bool) {
    switch start {
    case .list(let macs, let serial):
      self.init(list: macs, serial: serial, isNewest: true)
    // As a Keychain that couldn't say at launch says now: no list was ever saved.
    case .empty:
      self.init(list: PairedMacs(), serial: latest, isNewest: true)
    // Only read: the next read tries again.
    case .unconfirmed:
      self.init(list: PairedMacs(), serial: nil, isNewest: false)
    // No Mac in a list given up is let in.
    case .lost:
      self.init(list: PairedMacs(), serial: lossStands ? latest : nil, isNewest: lossStands)
    }
  }

  private init(list: PairedMacs, serial: UInt64?, isNewest: Bool) {
    self.list = list
    self.serial = serial
    self.isNewest = isNewest
  }
}
