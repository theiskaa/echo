/// This device's speaker as the session's sound uses it: a seam, live through AVAudioEngine and faked in tests. It is
/// opened only once the shared Mac set up sound for an ask, and nothing of it runs before or after. Opened, it asks for
/// each chunk it plays, as many frames as it plays at once, so the sound waiting is timed by the speaker's own clock.
public struct SoundOutput: Sendable {
  /// Fills the first `frames` frames of a chunk to play, interleaved; the chunk holds at least that many.
  public typealias Pull = @Sendable (_ chunk: inout [Float], _ frames: Int) -> Void
  /// Opens a speaker; nil when it can't.
  typealias Open =
    @Sendable (
      _ channels: Int,
      _ pull: @escaping Pull,
      _ ended: @escaping @Sendable () -> Void,
      _ moved: @escaping @Sendable (OutputMark) -> Void
    ) async -> SoundSink?

  /// Opens the speaker for sound of this many channels at 48 kHz, which pulls each chunk it plays, calls `ended` once
  /// if the output changes under it and it stops, and `moved` with the output it goes on to when it follows a new one;
  /// nil when it can't.
  let open: Open
  /// Where the device's output stands now, read as the person presses.
  let mark: @Sendable () -> OutputMark
  /// Whether the output a press was made on went away since, as headphones taken out: read from the device as it is
  /// asked, whether or not a speaker was open to hear of it, so one between two speakers is never missed.
  let lost: @Sendable (OutputMark) -> Bool

  /// An output from its open, whose going away is never told.
  ///
  /// - Parameter open: Opens the speaker; nil when it can't.
  public init(
    open:
      @escaping @Sendable (_ channels: Int, _ pull: @escaping Pull, _ ended: @escaping @Sendable () -> Void) async
      -> SoundSink?
  ) {
    let opens: Open = { channels, pull, ended, _ in await open(channels, pull, ended) }
    self.init(open: opens, mark: { OutputMark() }, lost: { _ in false })
  }

  /// An output from its open, and how it tells its going away.
  ///
  /// - Parameters:
  ///   - open: Opens the speaker; nil when it can't.
  ///   - mark: Where the output stands now.
  ///   - lost: Whether the output a press was made on went away since.
  init(
    open: @escaping Open,
    mark: @escaping @Sendable () -> OutputMark,
    lost: @escaping @Sendable (OutputMark) -> Bool
  ) {
    self.open = open
    self.mark = mark
    self.lost = lost
  }

  /// None: sound is never heard, and every setup is unavailable.
  public static let none = SoundOutput(open: { _, _, _ in nil })
}
