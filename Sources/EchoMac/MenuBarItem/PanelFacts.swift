import EchoFront
import EchoHost
import EchoLink
import EchoUI
import Foundation

/// What the menu bar panel draws from, read as it draws.
struct PanelFacts {
  /// Whether this Mac is shared.
  var sharing: Bool
  /// The shared Mac's state.
  var host: HostState
  /// When the Mac using this one came in.
  var since: Date?
  /// The Macs to list, from ``MacDirectory/listed``.
  var macs: [ListedMac]
  /// How many of them to list at most: every one unless given, as in the main window's sidebar.
  var most = Int.max
  /// Where opening a Mac has got to.
  var connection: Connection
  /// What went wrong, if anything.
  var problem: Problem?
  /// Whether a look is under way, so an empty list says so rather than that nothing was found.
  var looking = false
  /// Whether Local Network is off for Echo, as a look last found it, which an empty list then says.
  var localNetworkOff = false
  /// The address of the Mac open here, until its visit ends.
  var visiting: String?
  /// The visit as it shows, which finds its Mac's row wherever a look lists it now.
  var visit: VisitShown?
  /// The names and icons the person chose, which the rows show over the Macs' own.
  var looks = MacLooks()
  /// The time now, for when the Mac using this one came in if not known.
  var now: Date
  /// Whether an install holds the sharing switch as it hands sharing over.
  var handingOver = false
  /// Whether each permission is on.
  var permissions: [Permission: Bool] = [:]
  /// The permissions the person was asked for.
  var asked: Set<Permission> = []
  /// Whether Echo is about to open again: reopening, or closed for an update.
  var reopening = false
  /// The status colour.
  var statusColor = StatusColor.system
  /// This Mac's macOS, which names the permissions; as before macOS 27 unless given.
  var macOS = OperatingSystemVersion()
}
