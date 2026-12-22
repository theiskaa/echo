import EchoFront
import EchoUI

/// What the person keeps on this device that the window draws by: this device's name as typed and what the Macs call
/// it meanwhile, the pad's corner, the keys row's cards and how fingers point on each paired Mac.
nonisolated struct PreferenceFacts {
  /// This device's name as typed, if it was; its field shows until this device first pairs.
  var name: String?
  /// What the Macs call this device until the person names it, which its field shows while empty.
  var ownName: String
  /// The pad's corner as the person has it.
  var padPlaces = PadPlacesState()
  /// The keys row's cards as taking control would show them, where the watching bar stands meanwhile.
  var rowCards = KeyRowCapPresenter.cards(KeyRowChoice(), hardwareKeyboard: false)
  /// Whether the keys row would show once the person takes control, as they chose with Show Keys.
  var rowWanted = true
  /// Whether the watching bar holds Actions, wherever the person placed it in the row, as on an iPhone, whose window
  /// has no bar of its own for it.
  var actions = false
  /// How fingers point on each paired Mac the person picked a way for, by the Mac's ``ListedMac/choiceID``.
  var picks: [String: TouchMode] = [:]
}
