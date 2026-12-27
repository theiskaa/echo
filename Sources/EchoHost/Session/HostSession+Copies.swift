import EchoLink
import EchoWire

extension HostSession {
  /// What was copied here goes as the viewer lets go, and to an iPhone or iPad also as it is made
  /// (``watchCopies(_:)``): text as it is, files or a picture as an offer the viewer may fetch, only while it may
  /// control this Mac and the screen isn't locked, checked before the read, after it and again as it goes,
  /// Accessibility then asked afresh, so nothing read across a lock, Accessibility going off or
  /// the end from here leaves; until then a copy waits on the clipboard. Any newer copy that goes withdraws the offer
  /// standing. Each notice of a copy that can't go is said once a session. A let go that sent nothing, as nothing new
  /// was copied here or what was can't go, is answered so at once, as the viewer may be waiting for what was copied.
  ///
  /// - Parameters:
  ///   - wires: What the session's tasks share.
  ///   - offers: The offers standing.
  /// - Throws: ``LinkError`` when the link ends.
  func clipboard(_ wires: Wires, _ offers: Offers) async throws(LinkError) {
    var said = (notAllowed: false, unreadable: false)
    for await read in wires.copies {
      let went = try await sendCopy(read, wires, offers, said: &said)
      if !went, read.turns == nil {
        try await link.control.send(.nothingCopied(NothingCopied(heard: read.letGoes)))
      }
    }
  }

  // Sends what one read finds copied here, under the rules of ``clipboard(_:_:)``: whether anything went to the
  // viewer, a notice that it can't go counted.
  private func sendCopy(
    _ read: CopyRead,
    _ wires: Wires,
    _ offers: Offers,
    said: inout (notAllowed: Bool, unreadable: Bool)
  ) async throws(LinkError) -> Bool {
    let gate = wires.gate
    let posting = posting
    // Still allowed now: the gate as last seen, and Accessibility asked again, as the gate sees it only each second;
    // and the screen unlocked as the read was asked and since, as posting sees it, which hears of a lock first.
    let goes: @Sendable () -> Bool = {
      gate.goes(.offers, since: read.stops) && !read.locked && posting.lockState() == (false, read.locks)
    }
    // Offers made while the copy is read or walked, as a drag, are newer than it: they stay, and it isn't offered.
    let before = await offers.issued
    // One made as the viewer held this Mac is read only while it still does: a let go since reads for itself.
    guard goes(), read.turns.map({ gate.lasts(.offers, since: $0) }) ?? true else {
      Log.sharing.notice("The copy here wasn't read: control or the screen stopped it")
      return false
    }
    guard let copy = await posting.copied() else {
      Log.sharing.info("Nothing new was copied here")
      return false
    }
    Log.sharing.notice("The copy here changed: \(copy.logged, privacy: .public)")
    // Files or a picture stopped here from now go at the next let go they may, as they never reached the viewer; text
    // read across a lock never leaves.
    guard goes() else {
      Log.sharing.notice("The copy here wasn't sent: control or the screen stopped it as it was read")
      await posting.again()
      return false
    }
    // Only a copy that goes withdraws the offer standing, asked as it does: one macOS won't let this Mac read is
    // still unseen, and one read as control here ended leaves the offer as it is.
    let stands: @Sendable () -> Bool = { goes() && posting.mayControl() }
    switch copy {
    case .text(let text):
      // Asked just before it goes; the offers it takes the place of are withdrawn only once it went.
      guard stands() else {
        Log.sharing.notice("The copied text wasn't sent: control or the screen stopped it")
        return false
      }
      try await link.control.send(.clipboard(text))
      Log.sharing.notice("The copied text was sent")
      await offers.withdraw(through: before)
      return true
    case .notAllowed where !said.notAllowed:
      said.notAllowed = true
      Log.sharing.notice("The copy here wasn't read: Echo isn't set to Allow in Paste from Other Apps")
      try await say(.clipboardNotAllowed)
      return true
    case .files, .picture:
      guard stands() else {
        Log.files.notice("The copy here wasn't offered: control or the screen stopped it")
        await posting.again()
        return false
      }
      // The offer standing stays fetchable through the walk, which may be long, until this one takes its place.
      let looked = Offered.look(at: copy, files: files.source) { !goes() }
      guard stands() else {
        Log.files.notice("The copy here wasn't offered: control or the screen stopped it as it was looked through")
        await handBack(to: offers, since: before)
        return false
      }
      guard case .offered(let offered) = looked else {
        let why = looked.isUnreadable ? "files that can't all be read, or too many" : "a picture too big to hold"
        Log.files.notice("The copy here failed to be offered: \(why, privacy: .public)")
        // Nothing to offer: the offer before it is withdrawn all the same, as it is no longer what was copied.
        await offers.withdraw(through: before)
        guard looked.isUnreadable, !said.unreadable else {
          return false
        }
        said.unreadable = true
        try await say(.filesUnreadable)
        return true
      }
      // Asked again after the walk, a last time as it stands in the place of the offer before it: an offer names
      // what was copied.
      guard let message = await offers.stand(offered, since: before, while: stands) else {
        Log.files.notice("The copy here wasn't offered: something newer stood, or control or the screen stopped it")
        if !stands() {
          await handBack(to: offers, since: before)
        }
        return false
      }
      try await link.control.send(.filesOffered(message))
      Log.files.notice(
        """
        The copy here was offered as \(message.id, privacy: .public): \
        \(String(describing: message.purpose), privacy: .public), \(message.items, privacy: .public) items, \
        \(message.bytes, privacy: .public) bytes
        """
      )
      return true
    case .notAllowed, .unusable:
      return false
    }
  }

  // A copy stopped on its way to stand goes at the next let go it may, unless something newer stood meanwhile.
  private func handBack(to offers: Offers, since before: UInt32) async {
    if await offers.issued == before {
      await posting.again()
    }
  }

  /// While an iPhone or iPad holds this Mac, each copy made here goes to it as it is made, by the read a let go makes
  /// (``clipboard(_:_:)``): the clipboard's change count is looked at every ``CopyWatch/every``, only while the viewer
  /// may control this Mac and the screen isn't locked, and read once it stood still (``CopyWatch``). Nothing is looked
  /// at while the viewer doesn't hold this Mac, so a viewer only watching, or one that let go, costs nothing. A read is
  /// asked for under the gate's lock, so none comes after a let go to take the place of the let go's own, and goes only
  /// while the viewer holds this Mac as it was looked at and posting saw no lock since.
  ///
  /// - Parameter wires: What the session's tasks share.
  func watchCopies(_ wires: Wires) async {
    let gate = wires.gate
    var watch = CopyWatch()
    for await _ in wires.holdings {
      while (try? await waits.pause(CopyWatch.every)) != nil, gate.viewerHolds {
        guard gate.allows(.offers) else {
          continue
        }
        let count = await posting.copyCount()
        let lock = posting.lockState()
        guard !lock.locked, watch.looked(at: count) else {
          continue
        }
        gate.whileHeld(.offers) { stops, turns in
          wires.copy.yield(CopyRead(stops: stops, turns: turns, locks: lock.locks))
        }
      }
    }
  }
}
