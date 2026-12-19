/// What turns a packet's samples into Opus, as the cutter is made with it: Apple's encoder, or a stand-in in tests.
/// Used only where its cutter is, under the same lock.
struct SoundCodec {
  /// Encodes one packet's samples; nil when it made none of them.
  let encode: ([Float]) -> [UInt8]?
  /// Starts afresh, so nothing of the sound before carries into what comes next.
  let reset: () -> Void
}
