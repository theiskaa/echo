import EchoWire

extension Admission {
  /// The shared Mac's side: answers the hello and, for a viewer it doesn't know, pairs once the person allows it. The
  /// viewer shows a code for the person to compare, or proves it scanned the code this Mac shows.
  ///
  /// When the viewer is of another version, it is welcomed with this one, so it can say which to update, and refused.
  /// A viewer let in is welcomed again, as its session's first message.
  ///
  /// - Parameters:
  ///   - link: The new link.
  ///   - name: This Mac's name.
  ///   - paired: Whether the viewer may already connect here.
  ///   - approval: Decides about a new viewer.
  ///   - pause: The clock's sleep, which every deadline here waits on.
  /// - Returns: The viewer's hello: its name, named when it gave none, and the kind of device it is.
  /// - Throws: ``LinkError/declined(_:)`` when pairing isn't allowed, ``LinkError/inviteSpent(_:used:)`` when the code
  ///   the viewer scanned is good no more, ``LinkError/otherVersion(newer:)``, ``LinkError/garbled`` or
  ///   ``LinkError/closed`` when the viewer can't be let in, the last also, without a word to it, when this Mac
  ///   closed for an app update (``Approval/closed``), ``LinkError/pairedMacsUnsaved`` when it was allowed but
  ///   couldn't be saved, and was told no.
  public static func admit(
    _ link: Link,
    as name: String,
    paired: Bool,
    approval: Approval,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Hello {
    let first: ControlMessage
    do {
      first = try await nextMessage(on: link, pause: pause)
    } catch .otherVersion(let newer) {
      try await say(.welcome(Welcome(name: name, paired: false)), on: link, pause: pause)
      throw .otherVersion(newer: newer)
    }
    guard case .hello(let hello) = first else {
      throw .garbled
    }
    // A device that gives no name is still named, by what it is, in the prompt, the banner and the list.
    let viewer = Self.named(hello.name, device: hello.device)
    let said = Hello(name: viewer, device: hello.device)
    try await say(.welcome(Welcome(name: name, paired: paired)), on: link, pause: pause)
    guard !paired else {
      link.cleared()
      try await welcomeAgain(link, as: name, pause: pause)
      return said
    }
    let request: PairingRequest
    switch try await nextMessage(on: link, pause: pause) {
    case .pairCommit(let commit):
      request = try await compared(commit, with: said, on: link, approval: approval, pause: pause)
    case .pairInvite(let invite):
      request = try await scanned(invite.proof, by: said, on: link, approval: approval, pause: pause)
    default:
      throw .garbled
    }
    guard try await decision(request, approval.ask, while: link) else {
      try await say(.pairResult(PairResult(allowed: false)), on: link, pause: pause)
      throw .declined(viewer)
    }
    do {
      try await approval.remember(said)
    } catch {
      try await say(.pairResult(PairResult(allowed: false)), on: link, pause: pause)
      throw error
    }
    try await say(.pairResult(PairResult(allowed: true)), on: link, pause: pause)
    try await welcomeAgain(link, as: name, pause: pause)
    return said
  }

  // Once let in, the viewer is welcomed again, as paired, which says this Mac reads the ask for its tailnet's Macs: a
  // viewer asks only after it, as a Mac from before would end the session on the ask, and a viewer from before drops
  // a welcome in its session.
  private static func welcomeAgain(
    _ link: Link,
    as name: String,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) {
    try await say(.welcome(Welcome(name: name, paired: true)), on: link, pause: pause)
  }

  // The code's exchange: the viewer committed to its value, this Mac sends its own, and the code is made of both.
  private static func compared(
    _ commit: PairCommit,
    with viewer: Hello,
    on link: Link,
    approval: Approval,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> PairingRequest {
    try await begin(approval, with: viewer.name, on: link, pause: pause)
    let value = PairingBytes.random()
    try await say(.pairValue(PairValue(value: value)), on: link, pause: pause)
    guard case .pairReveal(let reveal) = try await nextMessage(on: link, pause: pause),
      PairingCode.reveals(reveal.value, commit.commitment)
    else {
      throw .garbled
    }
    let code = PairingCode(host: link.local, viewer: link.peer, hostValue: value, viewerValue: reveal.value)
    return PairingRequest(name: viewer.name, code: code, device: viewer.device)
  }

  // A scan: the proof is checked before the one exchange at a time, so a code another device used, or one that ran
  // out, gets its own answer even while another request waits. A good one is used only once its exchange began, so
  // a Mac that takes no pairing now leaves it good.
  private static func scanned(
    _ proof: PairingBytes,
    by viewer: Hello,
    on link: Link,
    approval: Approval,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> PairingRequest {
    if let spent = await approval.check(proof) {
      try await turnAway(viewer.name, spent, on: link, approval: approval, pause: pause)
    }
    try await begin(approval, with: viewer.name, on: link, pause: pause)
    if let spent = await approval.spend(proof) {
      try await turnAway(viewer.name, spent, on: link, approval: approval, pause: pause)
    }
    return PairingRequest(scanned: viewer.name, device: viewer.device)
  }

  private static func begin(
    _ approval: Approval,
    with viewer: String,
    on link: Link,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) {
    guard await approval.begin() else {
      guard await !approval.closed() else {
        throw .closed
      }
      try await say(.pairResult(PairResult(allowed: false)), on: link, pause: pause)
      throw .declined(viewer)
    }
    // The one exchange at a time, which `begin` limited: from here it waits on the person, not at the door.
    link.cleared()
  }

  // Every invite ends as this Mac closes for an update, which is no answer for a code that was good.
  private static func turnAway(
    _ viewer: String,
    _ spent: InviteSpent,
    on link: Link,
    approval: Approval,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Never {
    guard await !approval.closed() else {
      throw .closed
    }
    try await say(.inviteSpent(spent), on: link, pause: pause)
    throw .inviteSpent(viewer, used: spent == .used)
  }

  private static func nextMessage(
    on link: Link,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> ControlMessage {
    try await withDeadline(answerLimit, failure: .closed, pause: pause) { () async throws(LinkError) in
      try await link.control.receive(longest: unpairedLongest)
    }
  }

  // The viewer leaving ends the request. Nothing reads the lane meanwhile: a cancelled receive would end it.
  private static func decision(
    _ request: PairingRequest,
    _ ask: @escaping @Sendable (PairingRequest) async -> Bool,
    while link: Link
  ) async throws(LinkError) -> Bool {
    do {
      return try await withThrowingTaskGroup(of: Bool.self) { group in
        group.addTask {
          await ask(request)
        }
        group.addTask {
          await link.untilClosed()
          throw LinkError.closed
        }
        defer { group.cancelAll() }
        guard let allowed = try await group.next() else {
          throw LinkError.closed
        }
        return allowed
      }
    } catch let error as LinkError {
      throw error
    } catch {
      throw .closed
    }
  }
}
