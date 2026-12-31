import EchoLink
import EchoWire
import Testing

extension Link {
  /// Whether the next control message is the viewer's hello; `#require` it to stop a test when none came.
  public func saysHello() async throws -> Bool {
    guard case .hello = try await control.receive() else {
      return false
    }
    return true
  }

  /// The Mac's side of pairing, by hand, up to the code both people compare.
  public func pairByHand() async throws {
    try #require(await saysHello())
    try await control.send(.welcome(Welcome(name: "Studio", paired: false)))
    guard case .pairCommit = try await control.receive() else {
      Issue.record("no commitment came")
      return
    }
    try await control.send(.pairValue(PairValue(value: PairingBytes(InlineArray(repeating: 7)))))
    guard case .pairReveal = try await control.receive() else {
      Issue.record("no reveal came")
      return
    }
  }

  /// The Mac's side of letting a paired viewer in, by hand: its hello heard, and welcomed as `name`.
  public func welcome(as name: String = "Studio") async throws {
    try #require(await saysHello())
    try await control.send(.welcome(Welcome(name: name, paired: true)))
  }

  /// The welcome a Mac that reads the ask for its tailnet's Macs sends again once the viewer is let in, as its
  /// session's first message.
  public func welcomeAgain(as name: String = "Studio") async throws {
    try await control.send(.welcome(Welcome(name: name, paired: true)))
  }

  /// A paired viewer let in as Studio, then every clock probe answered at once, so the link never falls silent; every
  /// frame cap the viewer asks for goes to `caps`, and `closed` is called once the link has closed.
  public func letIn(
    caps: Recorder<FrameCap>? = nil,
    closed: @escaping @Sendable () -> Void = {}
  ) async throws {
    try await welcome()
    answer(caps: caps, closed: closed)
  }

  /// Every clock probe answered at once from now, as a Mac that let the viewer in does, so the link never falls
  /// silent; every frame cap the viewer asks for goes to `caps`, everything else to `other`, and `closed` is called
  /// once the link has closed.
  public func answer(
    caps: Recorder<FrameCap>? = nil,
    other: @escaping @Sendable (ControlMessage) -> Void = { _ in },
    closed: @escaping @Sendable () -> Void = {}
  ) {
    // Unstructured: answers until the link closes, as the test ends or drops it.
    Task {
      while let message = try? await control.receive() {
        switch message {
        case .clockProbe(let probe):
          let now = HostTime.now()
          try? await control.send(.clockReply(ClockReply(answering: probe, received: now, replied: now)))
        case .frameCap(let cap):
          caps?.record(cap)
        default:
          other(message)
        }
      }
      closed()
    }
  }
}
