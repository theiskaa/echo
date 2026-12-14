/// Where decoded sound plays, opened for one setup.
public struct SoundSink: Sendable {
  /// Plays samples, interleaved, after what was played before; dropped while too much waits to play.
  let play: @Sendable ([Float]) async -> Void
  /// Stops playing, dropping what waits, and lets other sound have the device back.
  let stop: @Sendable () async -> Void

  /// A sink from its halves.
  ///
  /// - Parameters:
  ///   - play: Plays samples, interleaved.
  ///   - stop: Stops playing.
  public init(play: @escaping @Sendable ([Float]) async -> Void, stop: @escaping @Sendable () async -> Void) {
    self.play = play
    self.stop = stop
  }
}
