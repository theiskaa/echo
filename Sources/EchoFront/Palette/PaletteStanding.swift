import EchoModel

/// Where the open visit stands, as the command palette tells which of its rows run now and why the others can't.
package enum PaletteStanding: Equatable, Sendable {
  /// Reaching the Mac, or waiting for it to let this device in.
  case opening
  /// Let in, with no picture to show yet, as while the Mac's display sleeps or it lacks Screen Recording.
  case noPicture
  /// Watching a Mac that may be controlled.
  case watching
  /// Controlling it.
  case controlling
  /// The Mac is locked.
  case locked
  /// The person there let this device watch only.
  case watchOnly
  /// Not until Accessibility is on for Echo there.
  case needsAccessibility
  /// The link dropped; trying again.
  case reconnecting

  /// Where a visit stands, from what its picture shows rather than what was chosen: a picture paused as the link went
  /// silent is reconnecting though the session is still in, one not yet drawn is no picture, and it is controlled only
  /// while input reaches the Mac (``InputRoute/reaches(_:)``).
  ///
  /// - Parameters:
  ///   - phase: Where the visit has got to.
  ///   - chrome: What its window shows.
  /// - Returns: Where it stands; nil once it ended.
  package static func of(_ phase: VisitPhase, chrome: ViewerChromeState) -> PaletteStanding? {
    switch phase {
    case .connecting, .waiting:
      return .opening
    case .reconnecting:
      return .reconnecting
    case .ended:
      return nil
    case .connected(let watching):
      if chrome.dimmed || chrome.reconnecting != nil {
        return .reconnecting
      }
      if watching.locked {
        return .locked
      }
      guard chrome.hasPicture else {
        return .noPicture
      }
      switch watching.control {
      case .watchOnly:
        return .watchOnly
      case .needsAccessibility:
        return .needsAccessibility
      case .allowed:
        return InputRoute.reaches(chrome) ? .controlling : .watching
      }
    }
  }
}
