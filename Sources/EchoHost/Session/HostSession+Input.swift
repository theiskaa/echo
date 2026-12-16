import EchoLink
import EchoWire

extension HostSession {
  /// What the viewer's primary button did, for the drag a press may begin here: down, up (or everything let go), or
  /// carried out of the picture.
  enum Press {
    // With how many times input had stopped being taken as it was posted, and its number among the primary presses
    // posted this session, which the poster numbers the same.
    case down(stops: Int, number: Int)
    case up
    case draggedOut
  }

  // How many times, and how far apart, a drag the press carried out is looked for: the app there begins its drag a few
  // points into the moves before the pointer left, which may still be on their way to it. Not measured: a guess that
  // waits at most 200 ms.
  private static let dragLooks = 3
  private static let dragLookAgain = Duration.milliseconds(100)

  /// Acknowledgements are stamped here, as they arrive, and input is handed to the poster without waiting on it, only
  /// while this viewer may control and Echo may post here, and only when it didn't wait out a stall on the way. When
  /// the viewer lets go, the person is leaving for their own Mac, so what was copied here goes with them, on its own
  /// task so a long copy never holds input back; and what the primary button does goes to the drag it may begin, the
  /// same way. What is posted goes on to the look at the focus it may bring, while the focus is followed, and the first
  /// key down after every key was up has this Mac's key repeat read again. Input is posted under the gate's lock
  /// (``InputGate/admit(_:)``), so none lands after the let go Accessibility going off makes.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError`` when the link ends.
  func input(_ wires: Wires) async throws(LinkError) {
    var freshness = InputFreshness()
    var presses = 0
    while true {
      let message = try await link.input.receive()
      let arrived = HostTime.now()
      if case .frameAck(let ack) = message {
        capturing.acknowledged(ack, arrived)
        freshness.heard(ack, arrived: arrived)
        continue
      }
      // An up goes to the drag a press may begin whether it is posted or not, as a press must never outlive it.
      switch message {
      case .letGo:
        wires.press.yield(.up)
      case .click(let click) where click.button == Click.primary && !click.down:
        wires.press.yield(.up)
      default:
        break
      }
      let posted = wires.gate.admit {
        guard freshness.admits(message, arrived: arrived) else {
          return false
        }
        post(message, wires)
        return true
      }
      guard let stops = posted else {
        continue
      }
      if wires.following.withLock({ $0 }), let found = FocusLook.after(message) {
        wires.look.yield(found)
      }
      // Each with the gate's stops as it was posted, so a lock and an unlock before its task reaches it still stop it.
      switch message {
      case .letGo:
        wires.copy.yield(stops)
      case .click(let click) where click.button == Click.primary && click.down:
        presses += 1
        wires.press.yield(.down(stops: stops, number: presses))
      case .draggedOut:
        wires.press.yield(.draggedOut)
      default:
        break
      }
    }
  }

  /// A drag here is offered as the viewer's pointer leaves the picture, once a press, only when it began under that
  /// press, as ``DragPress`` and ``DragGate`` say; one not begun yet is looked for again a moment later.
  ///
  /// - Parameters:
  ///   - wires: What the session's tasks share.
  ///   - offers: The offers standing.
  /// - Throws: ``LinkError`` when the link ends.
  func drags(_ wires: Wires, _ offers: Offers) async throws(LinkError) {
    let gate = wires.gate
    let looking = posting.drags
    var press = DragPress()
    for await moment in wires.presses {
      switch moment {
      case .down(let stops, let number):
        press.down(count: await looking.count(), stops: stops, number: number)
      case .up:
        press.up()
      case .draggedOut:
        // Only while this Mac still holds the very press it posted, asked afresh at each look.
        let held = { press.pressed(stops: gate.stops, held: posting.pressed()) }
        var named = await looking.named()
        for _ in 1..<Self.dragLooks where DragGate.mayYetBegin(named, pressed: held()) {
          try? await waits.drag(Self.dragLookAgain)
          named = await looking.named()
        }
        let pressed = held()
        guard
          let files = DragGate.offered(named, pressed: pressed, mayControl: gate.may(.offers), locked: gate.isLocked)
        else {
          continue
        }
        let message = await offers.stand(drag: files)
        // The press may have been let go of here while the offer was made.
        let still = held() == pressed
        press.offered()
        guard let message, still, gate.allows(.offers), posting.mayControl() else {
          await offers.withdraw()
          continue
        }
        try await link.control.send(.dragOffered(message))
      }
    }
  }

  /// What was copied here goes as the viewer lets go: text as it is, files or a picture as an offer the viewer may
  /// fetch, only while it may control this Mac and the screen isn't locked, checked before the read, after it and again
  /// as it goes, Accessibility then asked afresh, so nothing read across a lock, Accessibility going off or
  /// the end from here leaves; until then a copy waits on the clipboard. Any newer copy withdraws the offer standing.
  /// Each notice of a copy that can't go is said once a session.
  ///
  /// - Parameters:
  ///   - wires: What the session's tasks share.
  ///   - offers: The offers standing.
  /// - Throws: ``LinkError`` when the link ends.
  func clipboard(_ wires: Wires, _ offers: Offers) async throws(LinkError) {
    let gate = wires.gate
    var saidNotAllowed = false
    var saidUnreadable = false
    for await stops in wires.copies {
      // Still allowed now: the gate as last seen, and Accessibility asked again, as the gate sees it only each second.
      let goes = { gate.goes(.offers, since: stops) }
      guard goes(), let copy = await posting.copied(), goes() else {
        continue
      }
      // Only a copy that goes withdraws the offer standing: one macOS won't let this Mac read is still unseen.
      switch copy {
      case .text(let text):
        await offers.withdraw()
        guard goes(), posting.mayControl() else {
          continue
        }
        try await link.control.send(.clipboard(text))
      case .notAllowed where !saidNotAllowed:
        saidNotAllowed = true
        try await say(.clipboardNotAllowed)
      case .files, .picture:
        await offers.withdraw()
        switch Offered.look(at: copy, files: files.source) {
        case .offered(let offered):
          // Asked again after the walk, which may have been long: an offer names what was copied.
          guard let message = await offers.stand(offered), goes(), posting.mayControl() else {
            await offers.withdraw()
            continue
          }
          try await link.control.send(.filesOffered(message))
        case .unreadable where !saidUnreadable:
          saidUnreadable = true
          try await say(.filesUnreadable)
        case .unreadable, .none:
          break
        }
      case .notAllowed, .unusable:
        break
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

  // Posts input the gate let through, noting the keys it holds down here for when this Mac's key repeat is read again.
  private func post(_ message: InputMessage, _ wires: Wires) {
    posting.post(message)
    let lock = posting.lockState()
    if wires.repeatCheck.withLock({ $0.posted(message, locked: lock.locked, locks: lock.locks) }) {
      wires.checkRepeat.yield()
    }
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
