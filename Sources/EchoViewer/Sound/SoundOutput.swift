/// This device's speaker as the session's sound uses it: a seam, live through AVAudioEngine and faked in tests. It is
/// opened only once the shared Mac set up sound for an ask, and nothing of it runs before or after. Opened, it asks for
/// each chunk it plays, as many frames as it plays at once, so the sound waiting is timed by the speaker's own clock.
public struct SoundOutput: Sendable {
  /// Fills the first `frames` frames of a chunk to play, interleaved; the chunk holds at least that many.
  public typealias Pull = @Sendable (_ chunk: inout [Float], _ frames: Int) -> Void

  /// Opens the speaker for sound of this many channels at 48 kHz, which pulls each chunk it plays and calls `ended`
  /// once if the output changes under it and it stops; nil when it can't.
  let open:
    @Sendable (_ channels: Int, _ pull: @escaping Pull, _ ended: @escaping @Sendable () -> Void) async -> SoundSink?
  /// How many times the device's output went away, as headphones taken out, for the app's life: counted as it
  /// happens, whether or not a speaker was open to hear of it, so one between two speakers is never missed.
  let losses: @Sendable () -> UInt64

  /// An output from its open.
  ///
  /// - Parameters:
  ///   - open: Opens the speaker; nil when it can't.
  ///   - losses: How many times the device's output went away; none where it isn't counted.
  public init(
    open:
      @escaping @Sendable (_ channels: Int, _ pull: @escaping Pull, _ ended: @escaping @Sendable () -> Void) async
      -> SoundSink?,
    losses: @escaping @Sendable () -> UInt64 = { 0 }
  ) {
    self.open = open
    self.losses = losses
  }

  /// None: sound is never heard, and every setup is unavailable.
  public static let none = SoundOutput(open: { _, _, _ in nil })
}
