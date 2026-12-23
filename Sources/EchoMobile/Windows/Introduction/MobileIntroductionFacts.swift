import EchoFront
import EchoLink
import EchoUI

/// What the introduction's pages go by: the page the person is on, the device, the Macs a look found and how it went,
/// and the visit, which pairs a Mac on the page it began on.
nonisolated struct MobileIntroductionFacts {
  /// The page the person is on.
  var step: IntroductionStep
  /// The device, an iPhone or an iPad, which the welcome names.
  var here: Here
  /// The Macs listed, as found.
  var macs: [ListedMac] = []
  /// The names and icons shown.
  var looks = MacLooks()
  /// How the last look on this network went; nil until one has ended.
  var last: NearbyLook.Browse?
  /// Whether a look is under way.
  var looking = false
  /// The visit as it shows, until it is left.
  var visit: VisitShown?
}
