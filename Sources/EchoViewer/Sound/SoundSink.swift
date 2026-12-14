/// The speaker opened for one setup, taking its sound a chunk at a time on its own clock until it stops.
public struct SoundSink: Sendable {
  /// Stops playing, dropping what waits, and lets other sound have the device back. Nothing plays after it.
  let stop: @Sendable () async -> Void

  /// A sink from its stop.
  ///
  /// - Parameter stop: Stops playing.
  public init(stop: @escaping @Sendable () async -> Void) {
    self.stop = stop
  }
}
