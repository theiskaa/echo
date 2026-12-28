import EchoWire

/// The person's tailnet: the Macs and Linux computers on it, and what a session hands its viewer of it. A seam: the live one asks Tailscale
/// once each time, tests give lists.
public struct Tailnet: Sendable {
  /// The computers that may share, Macs first.
  public var macs: @Sendable () async -> [FoundMac]
  /// This Mac's own routes and its own user's other Macs, from one ask; nil without Tailscale or an answer.
  public var answer: @Sendable () async -> TailnetAnswer?

  /// Creates a tailnet from how to list its Macs and what a session hands its viewer.
  ///
  /// - Parameters:
  ///   - macs: Lists the Macs.
  ///   - answer: Gives this Mac's own routes and its own user's other Macs; no answer unless given.
  public init(
    macs: @escaping @Sendable () async -> [FoundMac],
    answer: @escaping @Sendable () async -> TailnetAnswer? = { nil }
  ) {
    self.macs = macs
    self.answer = answer
  }
}
