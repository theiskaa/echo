import EchoLink
import EchoWire
import Synchronization

extension HostSession {
  /// How long the viewer is given to close after it is told the session ended, so the notice isn't cut off.
  static let goodbye = Duration.milliseconds(500)

  /// Ended from here: input and sound stop for good and held keys are let go. The goodbye is said while every lane is
  /// still open, as a cancelled read would end its stream and the notice with it, with the picture stopping alongside:
  /// a link that doesn't take the notice, as a stalled one doesn't, never keeps the capture running (one replaced so
  /// ran 30–40 s longer). Handing over, the picture is kept for the next session before anything waits on the notice.
  /// Ending the group then cancels the readers.
  ///
  /// - Parameter wires: What the session's tasks share.
  /// - Throws: ``LinkError/closed`` once the session is ended from here.
  func end(_ wires: Wires) async throws(LinkError) {
    var closing = Closing.goodbye
    // Ended without saying how is a goodbye.
    for await next in ties.ended {
      closing = next
      break
    }
    wires.closeTailnet()
    guard !Task.isCancelled else {
      return
    }
    // Before anything waits: input is withdrawn for good, a key already queued never goes while every key held is let
    // go of, and nothing more of the Mac's sound goes, its capture stopping, while the goodbye is said. Handed over,
    // input only closes, as a transfer the link cut is taken up by the next session.
    if closing != .handOver {
      wires.gate.withdraw()
    }
    stopTaking(wires)
    // The picture stops, or handing over is kept for the next session, while held keys are let go of, as a drop being
    // posted may hold that up: no frame goes to this viewer meanwhile, and the next session finds the picture at once.
    async let settled: Void = settlePicture(closing, wires)
    await releaseInput(wires)
    // What other tasks send after it, the viewer ignores: it leaves on the notice.
    await Self.within(Self.goodbye, pause: waits.pause) { [closing] in await Self.tell(closing, on: link) }
    await settled
    if closing != .handOver {
      await Self.awaitClose(of: link, within: Self.goodbye, pause: waits.pause)
    }
    throw .closed
  }

  /// As the session's tasks end, before anything waits on them: no more input is taken, every key still queued is
  /// dropped, and nothing more of the Mac's sound goes. A transfer still going is not cancelled by it: one the link
  /// cut is kept to be taken up again.
  ///
  /// - Parameter wires: What the session's tasks share.
  func stopTaking(_ wires: Wires) {
    wires.gate.close()
    cutInput(wires)
    wires.soundGuard.end()
  }

  /// The session is over and none of its tasks runs: its own streams end, its input is let go of unless the end from
  /// here did so, and the posting stops watching, after any call a task made late. Unless the end from here dealt with
  /// the picture, it is left for the viewer, which may be back on a new link at once.
  ///
  /// - Parameter wires: What the session's tasks share.
  func close(_ wires: Wires) async {
    wires.finish()
    await releaseInput(wires)
    await posting.finish()
    if !wires.pictureSettled.withLock({ $0 }) {
      await ties.retire(capturing)
    }
    files.landing.folder.clear()
  }

  // Every key still queued is dropped at once, once: cut while the claim is held, so an end from here and the
  // session's tasks ending together never both cut, and neither lets go before the cut is over.
  private func cutInput(_ wires: Wires) {
    wires.inputCut.withLock { cut in
      guard !cut else {
        return
      }
      cut = true
      posting.cut()
    }
  }

  /// Everything held is let go of and the posting's queue ends, once: by the end from here before its goodbye, as the
  /// session's tasks end, or by the session's close, whichever comes first.
  ///
  /// - Parameter wires: What the session's tasks share.
  func releaseInput(_ wires: Wires) async {
    if Self.claim(wires.inputLetGo) {
      await posting.release()
    }
  }

  // Whether this caller is the first to claim `flag`, which stays claimed.
  private static func claim(_ flag: borrowing Mutex<Bool>) -> Bool {
    flag.withLock { claimed in
      defer { claimed = true }
      return !claimed
    }
  }

  // The end from here stops the picture, or, handing over, leaves it for the same viewer's next session.
  private func settlePicture(_ closing: Closing, _ wires: Wires) async {
    wires.pictureSettled.withLock { $0 = true }
    if closing == .handOver {
      await ties.retire(capturing)
    } else {
      await capturing.finish()
    }
  }

  /// Runs `work` for at most `limit`, then goes on without it: `work` must stop when cancelled, as a send and a wait
  /// on a stream do.
  ///
  /// - Parameters:
  ///   - limit: How long it is given.
  ///   - pause: The clock's sleep.
  ///   - work: The work.
  static func within(
    _ limit: Duration,
    pause: @escaping @Sendable (Duration) async throws -> Void,
    _ work: @escaping @Sendable () async -> Void
  ) async {
    await withTaskGroup(of: Void.self) { group in
      group.addTask { await work() }
      group.addTask { try? await pause(limit) }
      await group.next()
      group.cancelAll()
    }
  }

  /// Tells a viewer the session ended, then gives it a moment to close: for one turned away before any session.
  ///
  /// - Parameters:
  ///   - closing: How it ended.
  ///   - link: The viewer's link.
  ///   - pause: The clock's sleep.
  static func sayGoodbye(
    _ closing: Closing,
    on link: Link,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async {
    // A send the viewer never takes is given up too, so a Mac turned away can't hold up the end of sharing.
    await within(goodbye, pause: pause) { await tell(closing, on: link) }
    await awaitClose(of: link, within: goodbye, pause: pause)
  }

  // Tells the viewer its session ended, and first that another account came in front, where that is why.
  private static func tell(_ closing: Closing, on link: Link) async {
    if closing == .otherAccount {
      try? await link.control.send(.otherAccount(OtherAccount()))
    }
    try? await link.control.send(.notice(.ended))
  }

  /// Waits until the viewer closes the link, or `limit` passes, whichever comes first.
  ///
  /// - Parameters:
  ///   - link: The link.
  ///   - limit: How long a viewer that doesn't close is given.
  ///   - pause: The clock's sleep.
  static func awaitClose(
    of link: Link,
    within limit: Duration,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async {
    await within(limit, pause: pause) {
      await link.untilClosed()
    }
  }
}
