import EchoFront
import EchoLink

/// What the menu bar, Settings, the main window, the prompt and the banner ask of the app.
enum EchoAction: Equatable {
  /// Turns sharing on or off. `later` is for the choice made on the introduction: on, it is kept, and sharing starts
  /// once the introduction lets it (``EchoController/sharingWaits``).
  case share(Bool, later: Bool = false)
  /// The prompt's "Let it control this Mac".
  case promptControl(Bool)
  /// The prompt's "Remember it".
  case remember(Bool)
  /// The prompt's "Let it hear this Mac", which the sheet that pairs an iPhone or iPad asks too.
  case promptHear(Bool)
  /// The prompt's "Let it unlock this Mac", which the sheet that pairs an iPhone or iPad asks too.
  case promptUnlock(Bool)
  /// The person allowed the Mac whose request has this id.
  case allow(id: String)
  /// The person didn't.
  case decline(id: String)
  /// Ends the session of the Mac using this one.
  case endSession
  /// Stops the sound the Mac using this one hears, until it asks again.
  case stopSound
  /// Whether the paired device with this key may control this Mac, or only watch it.
  case letControl(KeyHash, Bool)
  /// The person here answered whether the paired Mac with this key may hear this one.
  case letHear(KeyHash, Bool)
  /// Whether a paired device may unlock this Mac from its lock screen, by its key.
  case letUnlock(KeyHash, Bool)
  /// Forgets a paired Mac, by its row's id.
  case forget(id: String)
  /// This Mac no longer opens a Mac as paired, by its row's id.
  case forgetOpened(id: String)
  /// Keeps the name and icon chosen for one of the other Macs, by its ``ListedMac/choiceID``.
  case keepLook(MacLook, id: String)
  /// Keeps the name and icon chosen for this Mac; the other devices are told the name from their next connection.
  case keepThisMacLook(MacLook)
  /// The person read that the Macs paired before must pair again, and put it away.
  case pairAgainSeen
}
