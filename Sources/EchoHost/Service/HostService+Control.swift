import EchoLink

extension HostService {
  /// The person here chose whether the Mac with this key may control this one, or only watch it: kept with its paired
  /// record, and, if it is connected now, true of its session from now on. A no stops its input, lets go of what it
  /// held and closes the lock screen to it at once, before the list is saved; a yes counts only once it is saved, and
  /// only for a Mac paired to connect here. Only the person here chooses; nothing a viewer sends does.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - allows: Whether it may.
  /// - Throws: ``LinkError/pairedMacsUnsaved`` when the list can't be saved; a yes then changes nothing.
  public func letControl(_ key: KeyHash, _ allows: Bool) async throws(LinkError) {
    defer {
      if !allows {
        controlNoes.end(key)
      }
    }
    if !allows {
      answerControl(key, false)
    }
    try await store.letControl(key, allows)
    let saved = await store.confirmed(key)
    // Read after the waits: a session that began meanwhile took its grant from the list as saved.
    answerControl(key, allows && mayControl(key, saved: saved))
  }

  /// Stops the Mac with this key controlling this one at once: the person here said no, and that holds before any save
  /// waits, even one for another Mac, for its session now and any it begins until the ``letControl(_:_:)`` saving that
  /// no ends.
  ///
  /// - Parameter key: Its key's hash.
  public func closeControl(_ key: KeyHash) {
    controlNoes.begin(key)
    answerControl(key, false)
  }

  /// Whether the Mac with this key may control this one: as its saved record says, unless a no for it is still being
  /// saved.
  ///
  /// - Parameters:
  ///   - key: Its key's hash.
  ///   - saved: Its record as saved.
  /// - Returns: Whether it may.
  func mayControl(_ key: KeyHash, saved: PairedMac?) -> Bool {
    saved?.mayConnectHere == true && saved?.mayControl == true && !controlNoes.holds(key)
  }

  // Without control there is no unlocking either, and control given back brings none: the record lost it as well.
  private func answerControl(_ key: KeyHash, _ allows: Bool) {
    guard let current, current.key == key else {
      return
    }
    if !allows {
      current.unlockGrant.answer(false)
    }
    current.controlGrant.answer(allows)
    if state.viewer != nil {
      state.viewerMayControl = current.controlGrant.isAllowed
    }
  }
}
