import EchoFront
import EchoLink
import EchoUI

/// What the main window draws from, beside its own state, read as it draws.
struct MainFacts {
  /// What the menu bar panel draws, with a row for every Mac, which the sidebar lists.
  var panel: PanelState
  /// The Macs the panel lists, as found, in the same order.
  var macs: [ListedMac]
  /// Whether the Macs paired could be read; nil until they were, as Echo opens.
  var macsKnown: Bool?
  /// What the Macs' pages say beyond their rows.
  var pages: PageFacts
  /// This Mac's name, as other Macs see it.
  var name: String
  /// This Mac's icon.
  var icon: MacIcon
  /// The names and icons shown for the other Macs, which the switch prompt names them by.
  var looks: MacLooks
  /// Whether a look for the other Macs can help: not without this Mac's key.
  var canLook: Bool
  /// Whether a look is under way.
  var looking: Bool
  /// Whether Local Network is off for Echo, as a look last found it.
  var localNetworkOff = false
  /// Whether each permission is on.
  var permissions: [Permission: Bool]
  /// The permissions the person was asked for.
  var asked: Set<Permission>
  /// Whether Echo is about to open again: reopening, or closed for an update.
  var reopening: Bool
  /// Whether the Mac using this one sees nothing, macOS refusing the picture even where Screen Recording reads as on.
  var pictureBlocked: Bool
  /// The address of the Mac being opened, if any.
  var opening: String?
  /// The address of the Mac open here, until its visit ends.
  var visiting: String?
  /// The visit as it shows, until it is closed or left.
  var visit: VisitShown?
  /// What the introduction draws from; nil while none of its pages shows.
  var introduction: MacIntroductionFacts?
  /// Whether the introduction was skipped, so the sidebar offers to finish it.
  var offersFinishing = false
}
