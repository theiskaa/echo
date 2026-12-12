extension PairedMacsStore {
  /// The paired Macs as the Keychain keeps them now, for showing and never for dialing: the list this device signed,
  /// no older than the newest it saved, chosen as the store chooses it. Nothing is written: no copy is repaired, no
  /// serial recorded and no loss let go, which stay the store's.
  ///
  /// - Parameters:
  ///   - keeping: Where the list is kept.
  ///   - seal: Checks the list; nil when this device keeps no key.
  /// - Returns: The Macs, in the order they were paired; none when no list can be trusted now.
  public static func kept(keeping: ListKeeping, seal: Seal?) -> [PairedMac] {
    guard let seal else {
      return []
    }
    let copies = ListCopies(keeping: keeping, file: nil, seal: seal)
    guard case .list(let macs, _) = copies.choose(recording: false).choice.start else {
      return []
    }
    return macs.macs
  }
}
