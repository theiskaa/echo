import EchoUI

extension Preferences {
  /// What a switch on the Mac's Picture page changes: Show Stats, or Save Energy.
  ///
  /// - Parameter event: The switch turned on or off.
  func apply(_ event: PictureEvent) {
    switch event {
    case .showStats(let on):
      showStats = on
    case .saveEnergy(let on):
      saveEnergy = on
    }
  }
}
