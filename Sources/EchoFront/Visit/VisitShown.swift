import EchoModel

/// A visit as the main window shows it: which Mac it is and which visit, what it shows, whether the Mac let this one in
/// and whether the visit ended, whether its picture has the card, how many times the person tried to use the picture
/// while only watching and switched between watching and controlling, whether control began with its picture, and
/// whether it was opened by a name or address typed, or began with a scan.
package struct VisitShown: Equatable {
  /// The address of the Mac visited, kept after the visit ended until it is closed.
  package let address: String
  /// The Mac visited, by its ``ListedMac/choiceID`` as the visit knows it, which stays as a look finds it elsewhere.
  package let choiceID: String
  /// Which visit it is: a new one, or the same Mac opened again, counts anew.
  package let serial: Int
  /// Which Mac opened it is: the serial it was opened under, which stays while it pauses and goes on, as a page the
  /// person chose over it stays chosen.
  package let opening: Int
  /// What it shows.
  package var chrome: ViewerChromeState
  /// Whether the Mac let this one in: connected, or reconnecting after it did.
  package let letIn: Bool
  /// Whether the visit ended, and shows how.
  package let ended: Bool
  /// Whether it ended with nothing answering as it was opened, or opened again after it ended.
  package let unanswered: Bool
  /// Whether it is pairing: the code being compared, or the other Mac asking its person to allow this device.
  package let pairing: Bool
  /// Whether its picture has the card.
  package let onStage: Bool
  /// Bumped each time the person tries to use the picture while only watching.
  package let pulse: Int
  /// Bumped each time the person's own choice switches between watching and controlling.
  package let switches: Int
  /// What Echo took control for while the person controls, as they asked for it by name while watching; nil once they
  /// chose Watch or Control themselves, and while they watch.
  package let takenFor: TakeReason?
  /// Whether control began with the visit's picture, as Settings' Start in Control says, and still stands or comes
  /// back as it began, the person not having chosen Watch or Control themselves since: nothing says how to take it.
  package let startedControlled: Bool
  /// Whether it was opened by a name or address the person typed, so it shows where they typed it.
  package let typed: Bool
  /// Whether it began with a scan of the code on the Mac's screen, so it shows where the person scanned.
  package let scanned: Bool
  /// The Mac's icon, as the person chose it or as its name suggests.
  package let icon: MacIcon

  /// Creates the visit as shown, its opening its serial unless given.
  package init(
    address: String,
    choiceID: String,
    serial: Int,
    opening: Int? = nil,
    chrome: ViewerChromeState,
    letIn: Bool,
    ended: Bool,
    unanswered: Bool = false,
    pairing: Bool = false,
    onStage: Bool,
    pulse: Int,
    switches: Int = 0,
    takenFor: TakeReason? = nil,
    startedControlled: Bool = false,
    typed: Bool = false,
    scanned: Bool = false,
    icon: MacIcon = .laptop
  ) {
    self.address = address
    self.choiceID = choiceID
    self.serial = serial
    self.opening = opening ?? serial
    self.chrome = chrome
    self.letIn = letIn
    self.ended = ended
    self.unanswered = unanswered
    self.pairing = pairing
    self.onStage = onStage
    self.pulse = pulse
    self.switches = switches
    self.takenFor = takenFor
    self.startedControlled = startedControlled
    self.typed = typed
    self.scanned = scanned
    self.icon = icon
  }
}
