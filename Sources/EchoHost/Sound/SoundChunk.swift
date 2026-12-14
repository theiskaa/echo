/// What the encoder makes of what the Mac plays: one Opus packet, or the moment sound fell silent.
enum SoundChunk: Equatable, Sendable {
  /// One Opus packet, with the host time of its first sample, in nanoseconds.
  case sound([UInt8], at: UInt64)
  /// The sound fell silent at this host time, in nanoseconds; nothing comes until it plays again.
  case quiet(at: UInt64)
}
