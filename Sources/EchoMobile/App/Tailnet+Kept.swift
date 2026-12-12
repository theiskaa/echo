import EchoLink
import Foundation

extension Tailnet {
  /// The tailnet as an iPhone or iPad knows it, which can't read Tailscale itself: the Macs its paired Macs handed
  /// over, as kept. The look asks it only while this device's path goes through a tunnel, as Tailscale's does
  /// (``MacSearch``'s tunnel), so with Tailscale off a look doesn't wait on Macs it can't reach. Each look says in the
  /// finding log what it asked, in counts.
  ///
  /// - Parameter preferences: Where the lists are kept.
  /// - Returns: The tailnet.
  static func kept(in preferences: MobilePreferences) -> Tailnet {
    Tailnet { @MainActor in
      let kept = preferences.tailnets
      Log.finding.notice("Tailnet: \(kept.line(at: .now), privacy: .public)")
      return kept.macs(at: .now)
    }
  }
}
