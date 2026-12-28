import EchoFront
import EchoUI

/// The person's choices at one moment, as presenters read them.
struct PreferenceValues: Equatable {
  var newMacsControl: Bool
  var showStats: Bool
  var saveEnergy: Bool
  var startsInControl: Bool
  var systemShortcuts: Bool
  var zoomsToType: Bool
  var checksForUpdates: Bool
  var statusColor: StatusColor
  var controlShortcut: ControlShortcut
  var asked: Set<Permission>
}
