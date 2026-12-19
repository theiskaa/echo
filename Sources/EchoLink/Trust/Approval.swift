import EchoWire

/// What the shared Mac's person and memory decide while a new Mac pairs, as
/// ``Admission/admit(_:as:paired:approval:pause:)`` asks it.
public struct Approval: Sendable {
  /// Whether a new exchange may start: one at a time, and only a few while pairing is on, so the code can't be
  /// tried again and again until it matches another Mac's.
  public var begin: @Sendable () async -> Bool
  /// Whether a scanned code's proof matches an invite this Mac holds good: nil when it does, else why not. Asked
  /// before ``begin``, so a code another device used is told apart from a Mac that takes no pairing now; a proof that
  /// matches none counts as a try.
  public var check: @Sendable (PairingBytes) async -> InviteSpent?
  /// Uses the invite a proof matches, once its exchange began: nil when it was still good, else why not.
  public var spend: @Sendable (PairingBytes) async -> InviteSpent?
  /// Asks the person to allow pairing, comparing the code when the request has one; cancelled if the viewer leaves
  /// first.
  public var ask: @Sendable (PairingRequest) async -> Bool
  /// Saves the viewer once allowed, before it is told so, as its hello said it: its name and its kind of device.
  public var remember: @Sendable (_ viewer: Hello) async throws(LinkError) -> Void
  /// Whether this Mac closed to new Macs for an app update: a request it can't take then ends without an answer, never
  /// a no or a code that ran out, as the viewer finds Echo here not answering until the new copy lets it in.
  public var closed: @Sendable () async -> Bool

  /// Creates the approval.
  ///
  /// - Parameters:
  ///   - begin: Whether a new exchange may start.
  ///   - check: Whether a proof matches an invite held good; none is, unless given.
  ///   - spend: Uses the invite a proof matches; none is held, unless given.
  ///   - ask: Asks the person.
  ///   - remember: Saves the allowed viewer.
  ///   - closed: Whether this Mac closed for an app update; never, unless given.
  public init(
    begin: @escaping @Sendable () async -> Bool,
    check: @escaping @Sendable (PairingBytes) async -> InviteSpent? = { _ in .ranOut },
    spend: @escaping @Sendable (PairingBytes) async -> InviteSpent? = { _ in .ranOut },
    ask: @escaping @Sendable (PairingRequest) async -> Bool,
    remember: @escaping @Sendable (_ viewer: Hello) async throws(LinkError) -> Void,
    closed: @escaping @Sendable () async -> Bool = { false }
  ) {
    self.begin = begin
    self.check = check
    self.spend = spend
    self.ask = ask
    self.remember = remember
    self.closed = closed
  }
}
