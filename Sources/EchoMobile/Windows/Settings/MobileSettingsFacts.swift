import EchoFront

/// What Settings draws from on iOS, beside what it keeps of its own, read as it draws.
nonisolated struct MobileSettingsFacts {
  /// What the Macs call this device until the person names it.
  var ownName: String
  /// The name chosen for this device, if one is.
  var look: MacLook
  /// The keyboard's choices, and the shortcut's recording.
  var keys: MobileKeysChoice
  /// How fingers point on a Mac with no pick of its own, as the person chose; nil for Automatically.
  var pointing: TouchMode?
  /// The Macs with their own way of pointing.
  var macs: [MacPointing] = []
  /// How fast Trackpad mode's pointer goes, as the person set it.
  var tracking: TrackingSpeed
  /// Whether the pad's corner stands on its left.
  var leftHanded: Bool
  /// Whether a drag on the pad holds after its lift until a tap.
  var dragLock: Bool
  /// Full screen, as the person has it.
  var fullScreen = FullScreenChoice()
  /// Whether Echo saves in Low Power Mode and Low Data Mode.
  var saveEnergy: Bool
  /// Whether a Mac opened is controlled from its first picture, where it allows that.
  var startsInControl: Bool
  /// Where files sent or pasted go on every Mac, as the person chose.
  var sentFiles: SentFiles
  /// The app's version.
  var version: String
  /// The device, which Settings' words name, and whose system a refused shortcut names.
  var here: Here
  /// Whether the device has a menu bar; with none, Never says the keyboard comes from the visit's ⋯ menu.
  var menuBar: Bool
}
