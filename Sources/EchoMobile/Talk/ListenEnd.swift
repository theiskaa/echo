/// How a listening ended (``Heard/ended(_:)``).
nonisolated enum ListenEnd: Equatable, Sendable {
  /// It was told to finish: every word settled, or the wait for the last ones ran out.
  case finished
  /// A call or another app took the microphone, or kept it from opening; what was heard stands.
  case taken
  /// This device has no microphone or changed to another, or the engine that hears words didn't open or stopped; what
  /// was heard stands.
  case unavailable
}
