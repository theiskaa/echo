/// What a listening tells as it goes (``Listen``).
nonisolated enum Heard: Equatable, Sendable {
  /// The first sound came from the microphone: speak now.
  case open
  /// How loud the last moment was, in even steps from 0 to 1, the oldest first.
  case levels([Float])
  /// The words so far: those that won't change any more, then those that may.
  case words(settled: String, open: String)
  /// It is over, the last thing told.
  case ended(ListenEnd)
}
