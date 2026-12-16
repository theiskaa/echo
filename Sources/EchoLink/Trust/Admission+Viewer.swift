import CryptoKit
import EchoWire

extension Admission {
  /// The viewer's side: says hello and, if the shared Mac doesn't know this one yet, pairs. A Mac this one hasn't
  /// pinned is trusted only through a code both people compared, where the person here confirms it and the person
  /// there allows it, or through an invite scanned off that Mac's own screen, whose key the link proved.
  ///
  /// - Parameters:
  ///   - link: The new link.
  ///   - macName: What the person calls the shared Mac, for the sentence when it doesn't let this one in.
  ///   - name: This device's name.
  ///   - device: What kind of device this is, which its hello says.
  ///   - knowsMac: Whether the shared Mac's key, as the handshake proved it, is already paired here.
  ///   - invite: The invite scanned off the shared Mac's screen, if any. A link whose key isn't the invite's is
  ///     refused before a word is said on it.
  ///   - asking: Called once the invite's proof is sent, as the person at the shared Mac is asked next.
  ///   - pause: The clock's sleep, which every deadline here waits on.
  ///   - confirm: Shows the code and returns whether the person here says it matches; cancelled when pairing ends
  ///     first.
  /// - Returns: The shared Mac's own name.
  /// - Throws: ``LinkError/unreachable(_:)`` when a paired Mac's link ends before an answer, as its welcome comes at
  ///   once, so one that never comes is a link that went, or a Mac closing for an update; ``LinkError/refused(_:)``
  ///   when another Mac's does, as when the shared Mac turns this one away at its door; ``LinkError/forgotten(_:)``
  ///   when the shared Mac knows this one but not the other way round;
  ///   ``LinkError/declined(_:)`` when either person doesn't confirm; ``LinkError/inviteSpent(_:used:)`` when the
  ///   invite is good no more; ``LinkError/otherKey(_:)`` when the link's key isn't the invite's;
  ///   ``LinkError/otherVersion(newer:)`` and ``LinkError/garbled`` when the two can't talk.
  public static func enter(
    _ link: Link,
    calling macName: String,
    as name: String,
    device: ViewerKind,
    knowsMac: Bool,
    invite: Invite? = nil,
    asking: @escaping @Sendable () -> Void = {},
    pause: @escaping @Sendable (Duration) async throws -> Void,
    confirm: @escaping @Sendable (PairingCode) async -> Bool
  ) async throws(LinkError) -> String {
    // Only the Mac that showed the code: another's link gets no proof, and never falls back to comparing a code the
    // person didn't ask to compare.
    guard invite.map({ $0.keyHash == link.peer }) ?? true else {
      throw .otherKey(macName)
    }
    let unanswered = knowsMac ? LinkError.unreachable(macName) : .refused(macName)
    let welcome = try await welcome(
      on: link,
      saying: Hello(name: name, device: device),
      refused: unanswered,
      pause: pause
    )
    // Named, as the shared Mac names a viewer that gives no name.
    let shared = named(welcome.name)
    if welcome.paired {
      // The person read that key off the Mac's own screen, which is what comparing the code stood for.
      guard knowsMac || invite != nil else {
        throw .forgotten(shared)
      }
      return shared
    }
    if let invite {
      let secret = SymmetricKey(data: invite.secret)
      let proof = InviteProof.make(with: secret, mac: link.peer, viewer: link.local)
      try await say(.pairInvite(PairInvite(proof: proof)), on: link, pause: pause)
      asking()
      guard try await allowed(by: shared, on: link, pause: pause) else {
        throw .declined(shared)
      }
      return shared
    }
    let value = PairingBytes.random()
    try await say(.pairCommit(PairCommit(commitment: PairingCode.commitment(to: value))), on: link, pause: pause)
    let hostValue = try await withDeadline(answerLimit, failure: .closed, pause: pause) { () async throws(LinkError) in
      switch try await link.control.receive(longest: unpairedLongest) {
      case .pairValue(let message):
        return message.value
      case .pairResult(let result) where !result.allowed:
        throw .declined(shared)
      default:
        throw .garbled
      }
    }
    try await say(.pairReveal(PairReveal(value: value)), on: link, pause: pause)
    let code = PairingCode(host: link.peer, viewer: link.local, hostValue: hostValue, viewerValue: value)
    guard try await bothConfirm(code, confirm, on: link, timeout: .declined(shared), pause: pause) else {
      throw .declined(shared)
    }
    return shared
  }

  // The shared Mac's answer to a proof: its person's decision, or that the invite is good no more.
  private static func allowed(
    by shared: String,
    on link: Link,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Bool {
    try await withDeadline(decisionWindow + answerLimit, failure: .declined(shared), pause: pause) {
      () async throws(LinkError) in
      switch try await link.control.receive(longest: unpairedLongest) {
      case .pairResult(let result):
        return result.allowed
      case .inviteSpent(let spent):
        throw .inviteSpent(shared, used: spent == .used)
      default:
        throw .garbled
      }
    }
  }

  // The person here and the person there decide in either order, within the one window the code stays up; the first
  // no ends it, and so does the link ending once the other Mac said yes, which nothing else would hear while the person
  // here still decides.
  private static func bothConfirm(
    _ code: PairingCode,
    _ confirm: @escaping @Sendable (PairingCode) async -> Bool,
    on link: Link,
    timeout: LinkError,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Bool {
    try await withDeadline(decisionWindow + answerLimit, failure: timeout, pause: pause) {
      () async throws(LinkError) in
      do {
        return try await withThrowingTaskGroup(of: Decision.self) { group in
          group.addTask {
            .here(await confirm(code))
          }
          group.addTask {
            guard case .pairResult(let result) = try await link.control.receive(longest: unpairedLongest) else {
              throw LinkError.garbled
            }
            return .there(result.allowed)
          }
          defer { group.cancelAll() }
          var yeses = 0
          while let decision = try await group.next() {
            switch decision {
            case .here(false), .there(false):
              return false
            case .there(true):
              // Nothing more is read once the other Mac said yes: its session's messages come next.
              group.addTask {
                await link.untilClosed()
                throw LinkError.closed
              }
              yeses += 1
            case .here(true):
              yeses += 1
            }
            if yeses == 2 {
              return true
            }
          }
          throw LinkError.closed
        }
      } catch let error as LinkError {
        throw error
      } catch {
        throw .closed
      }
    }
  }

  // One person's decision on the code: the one here, or the one at the shared Mac.
  private enum Decision: Sendable {
    case here(Bool)
    case there(Bool)
  }

  // A Mac that closes the connection or never answers didn't let this one in, for whatever reason `refused` says.
  private static func welcome(
    on link: Link,
    saying hello: Hello,
    refused: LinkError,
    pause: @escaping @Sendable (Duration) async throws -> Void
  ) async throws(LinkError) -> Welcome {
    do {
      try await say(.hello(hello), on: link, pause: pause)
      return try await withDeadline(answerLimit, failure: refused, pause: pause) { () async throws(LinkError) in
        // Read at the limit for a Mac not yet trusted, as the shared Mac reads this one.
        guard case .welcome(let welcome) = try await link.control.receive(longest: unpairedLongest) else {
          throw .garbled
        }
        return welcome
      }
    } catch .closed {
      throw refused
    }
  }
}
