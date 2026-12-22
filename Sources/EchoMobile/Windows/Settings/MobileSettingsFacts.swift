import EchoFront
import EchoLink

/// What Settings draws from on iOS, beside what it keeps of its own, read as it draws.
nonisolated struct MobileSettingsFacts {
  /// What the Macs call this device until the person names it.
  var ownName: String
  /// The Macs this device is paired with.
  var paired: [PairedMac]
  /// The names and icons shown, this device's and a Mac's being changed among them as the editor has them.
  var looks: MacLooks
  /// The keyboard's choices, and the shortcut's recording.
  var keys: MobileKeysChoice
  /// How fingers point on a Mac with no pick of its own, as the person chose; nil for Automatically.
  var pointing: TouchMode?
  /// How fast Trackpad mode's pointer goes, as the person set it.
  var tracking: TrackingSpeed
  /// Whether the pad's corner stands on its left.
  var leftHanded: Bool
  /// Whether a drag on the pad holds after its lift until a tap.
  var dragLock: Bool
  /// How fingers point on each Mac the person picked a way for, by the Mac's ``ListedMac/choiceID``.
  var picks: [String: TouchMode]
  /// Whether Echo saves in Low Power Mode and Low Data Mode.
  var saveEnergy: Bool
  /// Where files sent or pasted go on every Mac, as the person chose.
  var sentFiles: SentFiles
  /// Whether the device's screen sleeps sooner in Low Power Mode.
  var sleepsSooner: Bool
  /// The app's version.
  var version: String
  /// The app's build.
  var build: String
  /// The device, which Settings' words name, and whose system a refused shortcut names.
  var here: Here
  /// Whether the device has a menu bar; with none, Never says the keyboard comes from View in the bar.
  var menuBar: Bool
}
