import EchoLink
import EchoWire

extension HostSession {
  // How many times, and how far apart, a drag the press carried out is looked for: the app there begins its drag a few
  // points into the moves before the pointer left, which may still be on their way to it. Not measured: a guess that
  // waits at most 200 ms.
  private static let dragLooks = 3
  private static let dragLookAgain = Duration.milliseconds(100)

  /// Acknowledgements are stamped here, as they arrive, and input is handed to the poster without waiting on it, only
  /// while this viewer may control and Echo may post here, and only when it didn't wait out a stall on the way. When
  /// the viewer lets go, the person is leaving for their own Mac, so what was copied here goes with them, on its own
  /// task so a long copy never holds input back; input of its own makes an iPhone or iPad hold this Mac, which looks
  /// for copies as they are made (``watchCopies(_:)``). A drag the pointer carries out is the poster's to hand on, in
  /// turn (``drags(_:_:)``). What is posted goes on to the look at the focus it may bring, while the focus is
  /// followed, and the first key down after every key was up has this Mac's key repeat read again. Input is posted
  /// under the gate's lock (``InputGate/admit(_:)``), so none lands after the let go Accessibility going off makes.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func input(_ wires: Wires) async throws(LinkError) {
    var freshness = InputFreshness()
    var letGoes: UInt32 = 0
    while true {
      let message = try await link.input.receive()
      let arrived = HostTime.now()
      if case .frameAck(let ack) = message {
        capturing.acknowledged(ack, arrived)
        freshness.heard(ack, arrived: arrived)
        continue
      }
      // A let go ends every paste offered before it, whether it is posted or not.
      if case .letGo = message {
        wires.gate.viewerLetGo()
        letGoes &+= 1
      }
      var went = message
      var lock = (locked: false, locks: 0)
      let posted = wires.gate.admit {
        guard freshness.admits(message, arrived: arrived) else {
          // A late paste leaves its text on the clipboard, as its ⌘V, late, isn't posted.
          guard case .paste(let paste) = message else {
            return false
          }
          went = .clipboard(paste.text)
          lock = post(went, wires)
          return true
        }
        lock = post(message, wires)
        return true
      }
      guard let stops = posted else {
        continue
      }
      // Input posting dropped, as the screen locked before the gate heard of it, moved no focus to look at.
      if !lock.locked, wires.following.withLock({ $0 }), let found = FocusLook.after(went) {
        wires.look.yield((found, stops, lock.locks))
      }
      // With the gate's stops as it was posted, so a lock and an unlock before its task reaches it still stop it.
      if case .letGo = message {
        wires.copy.yield(CopyRead(stops: stops, letGoes: letGoes))
      } else if !lock.locked, watchesCopies, wires.gate.viewerHeld() {
        wires.holding.yield()
      }
    }
  }

  // Whether each copy here is looked for as it is made, for an iPhone or iPad.
  private var watchesCopies: Bool {
    CopyWatch.watches(device)
  }

  /// A drag here is offered as the viewer's pointer leaves the picture, once a press, only when it began under that
  /// press: the poster hands each exit on in turn with the press it posted and still holds, its drag pasteboard count
  /// as it went down, and whether a move of its own dragged it since (``HeldPress``, ``DragGate``). One not begun yet
  /// is looked for again a moment later. The press is asked after again at each look, and by the offers as the offer
  /// stands, so one let go of meanwhile, one someone at this Mac pressed too, or input stopping, never offers, nor
  /// withdraws an offer newer than its own.
  ///
  /// - Parameters:
  ///   - wires: What the session's tasks share.
  ///   - offers: The offers standing.
  /// - Throws: ``LinkError`` when the link ends.
  func drags(_ wires: Wires, _ offers: Offers) async throws(LinkError) {
    let gate = wires.gate
    let posting = posting
    let looking = posting.drags
    var offered: Int?
    for await exit in posting.exits {
      guard let press = exit, press.dragged, press.number != offered else {
        continue
      }
      let stops = gate.stops
      let holds: @Sendable () -> Bool = { posting.pressed() == press && gate.stops == stops }
      var named = await looking.named()
      for _ in 1..<Self.dragLooks where DragGate.mayYetBegin(named, pressed: press.count) && holds() {
        try? await waits.drag(Self.dragLookAgain)
        named = await looking.named()
      }
      guard holds(),
        let files = DragGate.offered(named, pressed: press.count, mayControl: gate.may(.offers), locked: gate.isLocked)
      else {
        continue
      }
      offered = press.number
      let goes: @Sendable () -> Bool = { holds() && gate.allows(.offers) && posting.mayControl() }
      // Stands in the place of the offer before it as it is asked a last time, then goes.
      guard let message = await offers.stand(drag: files, while: goes) else {
        continue
      }
      try await link.control.send(.dragOffered(message))
    }
  }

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
    // a copy made as the viewer held this Mac only with the screen unlocked since, as posting sees it.
    let goes: @Sendable () -> Bool = {
      gate.goes(.offers, since: read.stops) && (read.turns == nil || posting.lockState() == (false, read.locks))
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
    guard goes() else {
      Log.sharing.notice("The copy here wasn't sent: control or the screen stopped it as it was read")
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
        return false
      }
      // The offer standing stays fetchable through the walk, which may be long, until this one takes its place.
      let looked = Offered.look(at: copy, files: files.source)
      guard case .offered(let offered) = looked else {
        let why = looked.isUnreadable ? "files that can't all be read, or too many" : "a picture too big to hold"
        Log.files.notice("The copy here failed to be offered: \(why, privacy: .public)")
        // Nothing to offer: the offer before it is withdrawn all the same, as it is no longer what was copied.
        if stands() {
          await offers.withdraw(through: before)
        }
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

  /// The viewer hears at once whether it may control: watch only, or not until Accessibility is on here;
  /// Accessibility is checked again every second, so control comes back the moment the person turns it on. As it goes
  /// off, everything the viewer held is let go here, so no key stays noted as down and the next press isn't taken for
  /// a repeat.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func followAccessibility(_ wires: Wires) async throws(LinkError) {
    guard mayControl else {
      try await say(.watchOnly)
      return
    }
    var said = true
    repeat {
      let now = posting.mayControl()
      wires.gate.set(now) {
        post(.letGo(LetGo()), wires)
      }
      if now != said {
        said = now
        wires.follow.yield(.gate)
        try await say(now ? .controlBack : .accessibilityOff)
      }
    } while (try? await waits.pause(Self.recheck)) != nil && !Task.isCancelled
  }

  // Posts input the gate let through, noting the keys it holds down here for when this Mac's key repeat is read again:
  // whether the screen was locked as it went, which drops it, and how many times it had locked.
  @discardableResult
  private func post(_ message: InputMessage, _ wires: Wires) -> (locked: Bool, locks: Int) {
    let lock = posting.post(message)
    if wires.repeatCheck.withLock({ $0.posted(message, locked: lock.locked, locks: lock.locks) }) {
      wires.checkRepeat.yield()
    }
    return lock
  }

  /// The gate and the sound follow the lock at once, from the one reader of it, and the viewer is told in order
  /// beside it, so a slow notice never holds up a lock behind it. Locking lets go of every key held here, and nothing
  /// sent while locked is posted, so none counts as held for when this Mac's key repeat is read again. A notice older
  /// than the lock the gate started from is dropped: what the session read at once already says more.
  ///
  /// - Parameter wires: What the session's tasks share.
  func locks(_ wires: Wires) async {
    var last: Bool?
    let follow = { (locked: Bool) in
      wires.follow.yield(.gate)
      wires.soundGuard.lock(locked)
      // An unlocked screen at the start is the usual case, and says nothing.
      if last != nil || locked {
        wires.noticeLock.yield(locked)
      }
      last = locked
    }
    // The lock the gate started from, when posting had been told one, is followed first.
    if wires.gate.lockNumber > 0 {
      follow(wires.gate.isLocked)
    }
    for await notice in posting.locks where wires.gate.lock(notice) && notice.locked != last {
      follow(notice.locked)
    }
  }

  /// Tells the viewer as the screen locks and unlocks, in order.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func sayLocks(_ wires: Wires) async throws(LinkError) {
    for await locked in wires.lockNotices {
      try await say(locked ? .locked : .unlocked)
    }
  }
}
