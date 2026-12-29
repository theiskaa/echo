/// Whether Echo may use this device's microphone, as the person answered iOS.
nonisolated enum TalkAccess: Equatable, Sendable {
  /// iOS hasn't asked yet.
  case notAsked
  /// They let it.
  case allowed
  /// They didn't, or turned it off in the system's Settings.
  case denied
}
