extension PairedMacsStore {
  /// The paired Macs as this device's Keychain keeps them now, for showing and never for dialing: the list this device
  /// signed, no older than the newest it saved, chosen as the store chooses it. It reads and does nothing else: no key
  /// is made when none is kept, and nothing is signed or written, so no copy is repaired, no serial recorded and no
  /// loss let go, which stay the store's.
  ///
  /// - Returns: The Macs, in the order they were paired; none when this device keeps no key, or no list can be trusted
  ///   now, as before the first unlock.
  public static func kept() -> [PairedMac] {
    Identity.keptSeal(in: .available)
      .map { kept(keeping: .keychain(), seal: $0) } ?? []
  }

  // The same, of a list kept where the caller says and checked by its seal, which is used only to read.
  static func kept(keeping: ListKeeping, seal: Seal) -> [PairedMac] {
    let copies = ListCopies(keeping: keeping, file: nil, seal: seal.readOnly)
    guard case .list(let macs, _) = copies.choose(recording: false).choice.start else {
      return []
    }
    return macs.macs
  }
}
