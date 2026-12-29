/// One listening: what it hears, and the way to end it.
nonisolated struct Listen: Sendable {
  /// What it hears, which ends after ``Heard/ended(_:)``. Reading it no more closes the microphone at once.
  let heard: AsyncStream<Heard>
  /// The person is done: the microphone closes once the end of their last word is in, and the last words settle.
  let finish: @Sendable () -> Void
}
