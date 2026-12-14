/// This device's speaker as the session's sound uses it: a seam, live through AVAudioEngine and faked in tests. It is
/// opened only once the shared Mac set up sound for an ask, and nothing of it runs before or after.
public struct SoundOutput: Sendable {
  /// Opens the speaker for sound of this many channels at 48 kHz, which calls `ended` once if the output changes
  /// under it and it stops; nil when it can't.
  let open: @Sendable (_ channels: Int, _ ended: @escaping @Sendable () -> Void) async -> SoundSink?

  /// An output from its open.
  ///
  /// - Parameter open: Opens the speaker; nil when it can't.
  public init(open: @escaping @Sendable (_ channels: Int, _ ended: @escaping @Sendable () -> Void) async -> SoundSink?)
  {
    self.open = open
  }

  /// None: sound is never heard, and every setup is unavailable.
  public static let none = SoundOutput { _, _ in nil }
}
