import EchoLink
import Foundation

extension Tailnet {
  /// The tailnet as an iPhone or iPad knows it, which can't read Tailscale itself: the Macs its paired Macs handed
  /// over, as kept, asked only while this device's path goes through a tunnel, as Tailscale's does, so with Tailscale
  /// off a look doesn't wait on Macs it can't reach. Each look says in the finding log what it asked, in counts.
  ///
  /// - Parameters:
  ///   - preferences: Where the lists are kept.
  ///   - tunnel: Whether this device's path goes through a tunnel now.
  /// - Returns: The tailnet.
  static func kept(in preferences: MobilePreferences, tunnel: @escaping @Sendable () async -> Bool) -> Tailnet {
    Tailnet { @MainActor in
      guard await tunnel() else {
        Log.finding.notice("Tailnet: skipped, no tunnel")
        return []
      }
      let kept = preferences.tailnets
      Log.finding.notice("Tailnet: \(kept.line(at: .now), privacy: .public)")
      return kept.macs(at: .now)
    }
  }
}
