import EchoFront
import EchoLink
import Foundation

/// What Setup draws from, read as it draws.
struct SetupFacts {
  /// Whether this Mac is shared.
  var sharing: Bool
  /// Whether an update is handing sharing over to this copy, which rests the switch.
  var handingOver = false
  /// What went wrong with sharing, if anything.
  var problem: Problem?
  /// This Mac's own name, which its icon follows.
  var name: String
  /// The Macs known and found.
  var directory: MacDirectory
  /// Whether this Mac can look for others and be paired with: not without its key.
  var canLook = true
  /// Whether a look for them has ended since Echo opened, so an empty tailnet is one, and not one yet to be read.
  var hasLooked = true
  /// The names and icons chosen here.
  var looks: MacLooks
  /// Whether Tailscale is installed on this Mac.
  var tailscaleInstalled: Bool
  /// Whether each permission is on.
  var permissions: [Permission: Bool]
  /// Whether macOS refuses the Mac connected this Mac's picture.
  var pictureBlocked = false
  /// The permissions the person was asked for.
  var asked: Set<Permission>
  /// This Mac's macOS, which names the permissions.
  var macOS: OperatingSystemVersion
  /// Whether Echo is reopening, or closed for an update until it does.
  var reopening = false
}
