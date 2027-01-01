import EchoLink
import EchoWire

extension HostSession {
  // How many times, and how far apart, a drag the press carried out is looked for: the app there begins its drag a few
  // points into the moves before the pointer left, which may still be on their way to it. Not measured: a guess that
  // waits at most 200 ms.
  private static let dragLooks = 3
  private static let dragLookAgain = Duration.milliseconds(100)

  /// Acknowledgements are stamped here, as they arrive, and input is handed to the poster without waiting on it, only
  /// while this viewer may control and Echo may post here, and only when it didn't wait out a stall on the way, but for
  /// what lets go of something, Caps Lock, and typing that still goes where it was typed for; a modifier too late to be
  /// posted is held all the same (``InputFreshness``). When the viewer lets go, the person is leaving for their own
  /// Mac, so what was copied here goes with them, on its own task so a long copy never holds input back; input of its
  /// own makes an iPhone or iPad hold this Mac, which looks for copies as they are made (``watchCopies(_:)``). A drag
  /// the pointer carries out is the poster's to hand on, in turn (``drags(_:_:)``). What is posted has the pointer's
  /// shape read often again (``pointer(_:_:)``) and goes on to the look at the focus it may bring, while the focus is
  /// followed, and the first key down after every key was up has this Mac's key repeat read again. Input is posted
  /// under the gate's lock (``InputGate/admit(_:)``), so none lands after the let go that losing control makes, as the
  /// person here takes it back or Accessibility goes off.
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
        freshness.letGo()
        letGoes &+= 1
      }
      var went = message
      var lock = (locked: false, locks: 0)
      let posted = wires.gate.admit {
        guard freshness.admits(message, arrived: arrived, placed: posting.focusPlaced()) else {
          if case .key(let key) = message, InputFreshness.holds(key) {
            posting.hold(key.modifiers)
          }
          // A late paste leaves its text on the clipboard, as its ⌘V, late, isn't posted.
          guard case .paste(let paste) = message else {
            return false
          }
          went = .clipboard(paste.text)
          lock = Self.post(went, wires, posting)
          return true
        }
        lock = Self.post(message, wires, posting)
        return true
      }
      guard let stops = posted else {
        if case .open(let thing) = message, wires.gate.may(.keys) {
          posting.tellNotOpened(thing.ask)
        }
        continue
      }
      wires.cuePointer.yield(.input)
      // Input posting dropped, as the screen locked before the gate heard of it, moved no focus to look at.
      if !lock.locked, wires.following.withLock({ $0 }), let found = FocusLook.after(went) {
        wires.look.yield((found, stops, lock.locks))
      }
      // With the gate's stops and posting's lock as it was posted, so a lock and an unlock before its task reaches it
      // still stop it.
      if case .letGo = message {
        wires.copy.yield(CopyRead(stops: stops, letGoes: letGoes, locks: lock.locks, locked: lock.locked))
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

  /// Follows the person here letting this viewer control this Mac, or only watch it, for the session's life. The grant
  /// keeps what it tells, so that never holds the session, which holds the grant: neither would ever go.
  ///
  /// - Parameter wires: What the session's tasks share.
  func followControlGrant(_ wires: Wires) {
    ties.controlGrant.follow { [posting] allowed in
      Self.changeControl(wires, posting) { gate, letGo in
        if allowed, gate.controlNotice == .watchOnly {
          // For a viewer that only watched, Accessibility was last read as its session started.
          gate.set(posting.mayControl(), letGo: letGo)
        }
        gate.grant(allowed, letGo: letGo)
      }
    }
  }

  // Changes what the gate asks of control, letting go of everything the viewer held as it goes, so no key stays noted
  // as down and the next press isn't taken for a repeat; the door to the lock screen and the focus follow, and the
  // viewer is told. The door reads the gate again under its own lock, so of two changes at once it never keeps the
  // older.
  private static func changeControl(
    _ wires: Wires,
    _ posting: Posting,
    _ change: (InputGate, () -> Void) -> Void
  ) {
    change(wires.gate) { post(.letGo(LetGo()), wires, posting) }
    changeDoor(wires, posting) { $0.controls = wires.gate.controls }
    wires.follow.yield(.gate)
    wires.checkControl.yield()
  }

  /// The viewer hears at once whether it may control, and each time that changes: watch only, not until Accessibility
  /// is on here, or control back, which one that may as the session starts takes for granted. Changes that undo each
  /// other before they are told are not. This Mac's pointer is in the picture only while it may not: one that may draws
  /// its own. Asked of the picture first, and here alone, so the last asked is always the newest.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func sayControl(_ wires: Wires) async throws(LinkError) {
    var said: Notice?
    for await _ in wires.controlChecks {
      let now = wires.gate.controlNotice
      capturing.showPointer(now != .controlBack)
      if said == nil, now == .controlBack {
        // The session before may have marked control blocked here and never unmarked it.
        await ties.told(now)
      } else if now != said {
        try await say(now)
      }
      said = now
    }
  }

  /// Accessibility is checked every second from when the viewer may first control, so control comes back the moment the
  /// person turns it on. A viewer that fell silent (``ViewerSilence``) is let go of, once.
  ///
  /// - Parameter wires: What the session's tasks share.
  func followAccessibility(_ wires: Wires) async {
    await wires.gate.given.wait()
    repeat {
      let now = posting.mayControl()
      if now != wires.gate.posts {
        Self.changeControl(wires, posting) { $0.set(now, letGo: $1) }
      }
      if wires.silence.withLock({ $0.letsGo(at: waits.elapsed()) }) {
        Log.sharing.notice("The viewer fell silent: what it held is let go of")
        _ = wires.gate.admit {
          Self.post(.letGo(LetGo()), wires, posting)
          return true
        }
      }
    } while (try? await waits.pause(Self.recheck)) != nil && !Task.isCancelled
  }

  // Posts input the gate let through, noting the keys it holds down here for when this Mac's key repeat is read again:
  // whether the screen was locked as it went, which drops it, and how many times it had locked.
  @discardableResult
  private static func post(
    _ message: InputMessage,
    _ wires: Wires,
    _ posting: Posting
  ) -> (locked: Bool, locks: Int) {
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
    let follow = { (locked: Bool, atLockScreen: Bool) in
      if locked != last {
        wires.follow.yield(.gate)
        wires.soundGuard.lock(locked)
      }
      changeDoor(wires) { door in
        // An unlocked screen at the start is the usual case, and says nothing.
        if locked != last, last != nil || locked {
          wires.noticeLock.yield(.notice(locked ? .locked : .unlocked))
        }
        door.locked = locked
        door.atLockScreen = atLockScreen
      }
      last = locked
    }
    // The lock the gate started from, when posting had been told one, is followed first: at this account's own lock
    // screen only as that same notice says, so a newer one, still on its way, never opens the door early.
    let start = wires.gate.lockNumber
    if start > 0 {
      let notice = posting.lockNotice()
      follow(wires.gate.isLocked, notice.number == start && notice.atLockScreen)
    }
    // The lock screen giving way to another account, or back, while the screen stays locked, only moves the door.
    for await notice in posting.locks where wires.gate.lock(notice) {
      follow(notice.locked, notice.atLockScreen)
    }
  }

  /// Follows the person here letting this viewer unlock this Mac, or not, for the session's life.
  ///
  /// - Parameter wires: What the session's tasks share.
  func followUnlockGrant(_ wires: Wires) {
    ties.unlockGrant.follow { [posting] allowed in
      Self.changeDoor(wires, posting) { $0.granted = allowed }
    }
  }

  /// Follows this Mac's lid for the session's life: the door to the lock screen shuts while it is closed with nothing
  /// keeping the Mac awake, and the viewer hears in order with the lock's notices, from the first time it is.
  ///
  /// - Parameter wires: What the session's tasks share.
  func followLid(_ wires: Wires) async {
    var told = false
    var read = false
    for await closed in posting.lids {
      read = true
      changeDoor(wires) { $0.lidClosed = closed }
      if closed != told {
        told = closed
        wires.noticeLock.yield(.lid(Lid(closed: closed)))
      }
    }
    // A posting that never reads a lid has none to keep the door shut.
    if !read {
      changeDoor(wires) { $0.lidClosed = false }
    }
  }

  /// Tells the viewer as the screen locks and unlocks, whether it may unlock it, and whether the lid is closed, in
  /// order.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func sayLocks(_ wires: Wires) async throws(LinkError) {
    for await message in wires.lockNotices {
      if case .notice(let notice) = message {
        try await say(notice)
      } else {
        try await link.control.send(message)
      }
    }
  }

  // Changes the door to the lock screen: posting hears at once as it opens or closes, and the viewer hears whether it
  // may unlock this Mac in order with the lock's notices, all under the door's lock.
  func changeDoor(_ wires: Wires, _ change: (inout UnlockDoor) -> Void) {
    Self.changeDoor(wires, posting, change)
  }

  private static func changeDoor(_ wires: Wires, _ posting: Posting, _ change: (inout UnlockDoor) -> Void) {
    wires.unlockDoor.withLock { door in
      let was = door.isOpen
      change(&door)
      if door.isOpen != was {
        posting.unlocks(door.isOpen)
      }
      if let open = door.news() {
        wires.noticeLock.yield(.mayUnlock(MayUnlock(allowed: open)))
      }
    }
  }
}
