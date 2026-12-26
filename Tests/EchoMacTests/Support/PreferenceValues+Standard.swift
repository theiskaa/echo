import EchoFront
import EchoUI

@testable import EchoMac

extension PreferenceValues {
  static let standard = PreferenceValues(
    newMacsControl: true,
    showStats: false,
    saveEnergy: true,
    systemShortcuts: true,
    zoomsToType: false,
    checksForUpdates: true,
    statusColor: .system,
    controlShortcut: .standard,
    asked: []
  )
}
