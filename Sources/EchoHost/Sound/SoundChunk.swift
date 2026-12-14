/// What the Mac's sound comes to, packet by packet: one Opus packet, a packet's time the encoder failed on, or the
/// moment sound fell silent. Times are the host time of the packet's first sample, in nanoseconds.
enum SoundChunk: Equatable, Sendable {
  /// One Opus packet.
  case sound([UInt8], at: UInt64)
  /// A packet's time that has no packet, as the encoder failed on it: its number is used, so the viewer fills its
  /// time rather than playing what follows early.
  case lost(at: UInt64)
  /// The sound fell silent here; nothing comes until it plays again, as a new run.
  case quiet(at: UInt64)
}
