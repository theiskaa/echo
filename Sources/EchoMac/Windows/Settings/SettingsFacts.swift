import EchoFront
import EchoLink
import EchoUI
import Foundation

/// What Settings draws from, beside the window's own state, read as it draws.
struct SettingsFacts {
  /// Whether this Mac is shared.
  var sharing: Bool
  /// This Mac's own name.
  var name: String
  /// The paired Macs.
  var macs: [PairedMac]
  /// The paired Mac open from here, by its row; nil while none is.
  var openHere: String?
  /// The names and icons shown, with this Mac's as the editor shows them while it is open.
  var looks = MacLooks()
  /// The person's choices.
  var preferences: PreferenceValues
  /// Whether the control shortcut is being recorded.
  var recording = false
  /// What the last key typed while recording did.
  var typed: ShortcutTyped?
  /// Whether each permission is on.
  var permissions: [Permission: Bool]
  /// Whether macOS refuses the Mac connected this Mac's picture.
  var pictureBlocked = false
  /// Whether Echo opens at login.
  var openAtLogin: Bool
  /// Whether the last change to it didn't take.
  var openAtLoginFailed = false
  /// Whether it is on but waits for approval in System Settings.
  var openAtLoginWaits = false
  /// Whether Echo has this Mac's key, without which no code can be made.
  var canLook = true
  /// What went wrong, if anything.
  var problem: Problem?
  /// Whether Echo is about to open again: reopening, or closed for an update.
  var reopening = false
  /// Whether an install holds the sharing switch as it hands sharing over.
  var handingOver = false
  /// The app's version.
  var version: String
  /// Whether this build can update itself.
  var updates: Bool
  /// The version of macOS, which names the permissions.
  var macOS: OperatingSystemVersion
  /// What the sheet that pairs an iPhone or iPad keeps while it is up; nil when it isn't.
  var pairCode: PairCodeSession?
  /// The Mac asking to use this one now, if any, which that sheet asks about once it scanned the code.
  var request: PairingRequest?
  /// The choices that request is answered with, as the prompt and that sheet set them.
  var choice = PromptChoice()
  /// The time left to answer that request.
  var left = Duration.zero
}
