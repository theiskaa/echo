import EchoWire

/// The person's tailnet: the Macs on it, and this Mac's own routes into it. A seam: the live one asks Tailscale once
/// each time, tests give lists.
public struct Tailnet: Sendable {
  /// The Macs, online first.
  public var macs: @Sendable () async -> [FoundMac]
  /// This Mac's own routes: its MagicDNS name, then its addresses; nil without Tailscale or an answer.
  public var routes: @Sendable () async -> [TailnetRoute]?

  /// Creates a tailnet from how to list its Macs and this Mac's routes.
  ///
  /// - Parameters:
  ///   - macs: Lists the Macs.
  ///   - routes: Lists this Mac's own routes; no answer unless given.
  public init(
    macs: @escaping @Sendable () async -> [FoundMac],
    routes: @escaping @Sendable () async -> [TailnetRoute]? = { nil }
  ) {
    self.macs = macs
    self.routes = routes
  }
}
