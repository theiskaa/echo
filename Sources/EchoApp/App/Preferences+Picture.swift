import EchoUI

extension Preferences {
  /// What a switch on the Mac's Picture page changes: Show Stats. A Mac saves nothing while it shows another, so its
  /// page has no Save Energy, and that changes nothing here.
  ///
  /// - Parameter event: The switch turned on or off.
  func apply(_ event: PictureEvent) {
    switch event {
    case .showStats(let on):
      showStats = on
    case .saveEnergy:
      break
    }
  }
}
