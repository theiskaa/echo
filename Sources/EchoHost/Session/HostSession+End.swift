import EchoLink
import EchoWire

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
    wires.gate.withdraw()
    // Nothing more of the Mac's sound goes, and its capture stops, while the goodbye is said.
    wires.soundGuard.end()
    wires.hearSound.yield(.ended)
    // Before anything waits: a key already queued never goes while the posting finishes.
    posting.cut()
    await posting.finish()
    // Handing over, the picture is kept first, so the next session finds it at once whatever the notice takes.
    async let settled: Void = settlePicture(closing, wires)
    // What other tasks send after it, the viewer ignores: it leaves on the notice.
    await Self.within(Self.goodbye, pause: waits.pause) {
      try? await link.control.send(.notice(.ended))
    }
    await settled
    if closing == .goodbye {
      await Self.awaitClose(of: link, within: Self.goodbye, pause: waits.pause)
    }
    throw .closed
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
  ///   - link: The viewer's link.
  ///   - pause: The clock's sleep.
  static func sayGoodbye(on link: Link, pause: @escaping @Sendable (Duration) async throws -> Void) async {
    // A send the viewer never takes is given up too, so a Mac turned away can't hold up the end of sharing.
    await within(goodbye, pause: pause) {
      try? await link.control.send(.notice(.ended))
    }
    await awaitClose(of: link, within: goodbye, pause: pause)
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
