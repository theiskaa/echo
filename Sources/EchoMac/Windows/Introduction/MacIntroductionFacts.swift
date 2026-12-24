import EchoFront
import EchoLink
import EchoUI
import Foundation

/// What the introduction draws from beside the main window's own facts, read as it draws, and only while a page shows.
struct MacIntroductionFacts {
  /// The page.
  var step: IntroductionStep
  /// The use picked on its page, until the person leaves it; nil until they pick one.
  var picked: Bool?
  /// Whether the person ever said if this Mac is shared; Echo changing that by itself, as after an update, isn't it.
  var hasChosen: Bool
  /// Whether they chose to share it. The pages go by this, never by whether sharing runs.
  var shares: Bool
  /// Whether that sharing hasn't started yet (``EchoController/sharingWaits``), so no page says a device can get in.
  var sharingWaits = false
  /// Whether Echo reopened on this page, until the person leaves it.
  var isBack = false
  /// The permissions asked for on their page, and which of them it is on.
  var asked = PermissionsAsked()
  /// This Mac's macOS, which names the permissions.
  var macOS: OperatingSystemVersion
  /// What went wrong, if anything.
  var problem: Problem?
  /// The Macs known and found.
  var directory: MacDirectory
  /// How the last look on this network went; nil before the first has ended.
  var lastLook: NearbyLook.Browse?
  /// Whether Tailscale is installed on this Mac: a look then asks it too.
  var hasTailscale: Bool
  /// What the window's own code sheet keeps while it is up; nil when it isn't.
  var pairCode: PairCodeSession?
  /// The device asking to use this Mac now, if any, which that sheet asks about once it scanned the code.
  var request: PairingRequest?
  /// The choices that request is answered with.
  var choice = PromptChoice()
  /// The time left to answer it.
  var left = Duration.zero

  /// The use chosen on its page: the one picked, else what the person chose before, else to share.
  var use: Bool {
    picked ?? (hasChosen ? shares : true)
  }
}
