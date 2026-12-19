import EchoLink
import Foundation

/// What Setup draws from, read as it draws.
struct SetupFacts {
  /// Whether this Mac is shared.
  var sharing: Bool
  /// The Macs found on the person's tailnet.
  var onTailnet: [FoundMac]
  /// The Macs found on this network.
  var onNetwork: [FoundMac]
  /// Whether Tailscale is installed on this Mac.
  var tailscaleInstalled: Bool
  /// The person's choices.
  var preferences: PreferenceValues
  /// Whether each permission is on.
  var permissions: [Permission: Bool]
  /// What went wrong, if anything.
  var problem: Problem?
  /// Whether Echo is reopening.
  var reopening = false
  /// The version of macOS, which names the permissions.
  var macOS: OperatingSystemVersion
}
