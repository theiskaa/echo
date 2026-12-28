import EchoWire

/// What stops this Mac's picture.
enum HostError: Error, Equatable {
  /// Echo may not record the screen.
  case screenRecordingOff
  /// The display, converter or encoder couldn't start.
  case captureFailed
  /// The person here stopped it in macOS, as Stop in Echo does.
  case stoppedHere

  /// What the session is told of it.
  var notice: Notice {
    switch self {
    case .screenRecordingOff: .screenRecordingOff
    case .captureFailed: .pictureFailed
    case .stoppedHere: .ended
    }
  }
}
