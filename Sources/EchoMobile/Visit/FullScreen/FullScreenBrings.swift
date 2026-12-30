/// What a finger slid in from a side brings in full screen, as the person chose it for that side in Settings › Full
/// Screen, in the order Settings lists them. Each is kept by its word, so none is ever renamed.
nonisolated enum FullScreenBrings: String, CaseIterable, Sendable {
  /// Actions, the microphone, More, the arrows and the on-screen keyboard's key.
  case tools
  /// The person's keys.
  case keys
  /// Echo's on-screen keyboard, or takes it away.
  case keyboard
  /// Hears the person talk, and types what they say.
  case talk
  /// Nothing: a finger there is the Mac's, as anywhere else on it.
  case nothing
}
