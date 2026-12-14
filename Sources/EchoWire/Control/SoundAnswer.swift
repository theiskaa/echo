/// Where the shared Mac stands on a viewer's ask to hear it.
public enum SoundAnswer: Sendable, Equatable {
  /// Stopped, as the ask for none said.
  case off
  /// The viewer may not hear this Mac now, as while its screen is locked.
  case denied
  /// This Mac can't send sound, as with no encoder or no datagrams.
  case unavailable
  /// Ready to start once the viewer says it is ready.
  case configured(SoundSetup)
  /// Sound is going.
  case listening
  /// This Mac stopped on its own, as at a lock or when the person there stopped it.
  case stopped

  /// Whether the ask is over with it: every answer but configured and listening.
  public var ends: Bool {
    switch self {
    case .configured, .listening: false
    case .off, .denied, .unavailable, .stopped: true
    }
  }
}
