import EchoLink
import EchoWire
import Testing

extension Link {
  /// The Mac's side of pairing, by hand, up to the code both people compare.
  public func pairByHand() async throws {
    guard case .hello = try await control.receive() else {
      Issue.record("no hello came")
      return
    }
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
}
