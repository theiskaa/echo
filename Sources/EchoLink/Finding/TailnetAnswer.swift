import EchoWire
import Foundation

/// What one Tailscale answer gives a session to hand its viewer: this Mac's own routes into the tailnet, and the Macs
/// its own Tailscale user has there.
public struct TailnetAnswer: Equatable, Sendable {
  /// This Mac's own routes: its MagicDNS name, then its addresses.
  public var routes: [TailnetRoute]
  /// The Macs of this Mac's own Tailscale user, never this one, online first.
  public var macs: [TailnetMac]

  /// Creates an answer.
  ///
  /// - Parameters:
  ///   - routes: This Mac's own routes.
  ///   - macs: Its own user's other Macs.
  public init(routes: [TailnetRoute], macs: [TailnetMac] = []) {
    self.routes = routes
    self.macs = macs
  }

  /// The answer in `tailscale status --json`, read once for both; nil when the output isn't a status.
  ///
  /// - Parameter status: The command's output.
  init?(tailscaleStatus status: Data) {
    let decoder = JSONDecoder()
    guard let status = try? decoder.decode(TailscaleStatus.self, from: status) else {
      return nil
    }
    self.init(routes: TailnetRoute.routes(in: status), macs: TailnetMac.macs(in: status))
  }
}
