/// This device's speaker as the session's sound uses it: a seam, live through AVAudioEngine and faked in tests. It is
/// opened only once the shared Mac set up sound for an ask, and nothing of it runs before or after. Opened, it asks for
/// each chunk it plays, so the sound waiting is timed by the speaker's own clock.
public struct SoundOutput: Sendable {
  /// Fills one chunk to play, interleaved; its length says how many frames.
  public typealias Pull = @Sendable (_ chunk: inout [Float]) -> Void

  /// Opens the speaker for sound of this many channels at 48 kHz, which pulls each chunk it plays and calls `ended`
  /// once if the output changes under it and it stops; nil when it can't.
  let open:
    @Sendable (_ channels: Int, _ pull: @escaping Pull, _ ended: @escaping @Sendable () -> Void) async -> SoundSink?

  /// An output from its open.
  ///
  /// - Parameter open: Opens the speaker; nil when it can't.
  public init(
    open:
      @escaping @Sendable (_ channels: Int, _ pull: @escaping Pull, _ ended: @escaping @Sendable () -> Void) async
      -> SoundSink?
  ) {
    self.open = open
  }

  /// None: sound is never heard, and every setup is unavailable.
  public static let none = SoundOutput { _, _, _ in nil }
}
