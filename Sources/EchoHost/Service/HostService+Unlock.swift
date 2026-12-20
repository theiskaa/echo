import EchoLink

extension HostService {
  /// The person here chose whether the Mac with this key may unlock this one from its lock screen: kept with its
  /// paired record, and, if it is connected now, true of its session from now on. A no closes the lock screen to it at
  /// once, before the list is saved; a yes counts only once it is saved, and only for a Mac paired to connect here that
  /// may control this one. Only the person here chooses; nothing a viewer sends does.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; a yes then changes nothing.
  public func letUnlock(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    defer {
      if !allows {
        let left = (unlockClosing[key] ?? 0) - 1
        unlockClosing[key] = left > 0 ? left : nil
      }
    }
    if !allows, let current, current.key == key {
      current.unlockGrant.answer(false)
    }
    try await store.letUnlock(key, allows)
    let saved = await store.confirmed(key)
    // Read after the waits: a session that began meanwhile took its grant from the list as saved.
    guard let current, current.key == key else {
      return
    }
    current.unlockGrant.answer(allows && mayUnlock(key, saved: saved))
  }

  /// Closes the lock screen at once to the Mac with this key: the person here said no, and that holds before any save
  /// waits, even one for another Mac, for its session now and any it begins until the ``letUnlock(_:_:)`` saving that
  /// no ends.
  ///
  /// - Parameter key: Its key's hash.
  public func closeUnlock(_ key: KeyHash) {
    unlockClosing[key, default: 0] += 1
    guard let current, current.key == key else {
      return
    }
    current.unlockGrant.answer(false)
  }

  /// Whether the Mac with this key may unlock this one: as its saved record says, unless a no for it is still being
  /// saved.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - saved: Its record as saved.
  /// - Returns: Whether it may.
  func mayUnlock(_ key: KeyHash, saved: PairedMac?) -> Bool {
    saved?.mayUnlock == true && unlockClosing[key] == nil
  }
}
